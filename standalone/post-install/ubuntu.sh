#!/usr/bin/env bash
# Penguin Scripts — generated standalone file; see tools/generate-standalone.mjs.
# MIT License
#
# Copyright (c) 2026 Kayo
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
set -Eeuo pipefail

# ---- core/logging.sh ----
log() {
    local level=$1
    shift
    printf '[%s] [%s] %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$level" "$*" >&2
}

step() { log INFO "$@"; }

die() {
    local status=$1
    shift
    log ERROR "$@"
    exit "$status"
}

report_error() {
    log ERROR "${0##*/}: line $2 failed (exit $1)."
}

# ---- core/validation.sh ----
require_commands() {
    local command_name
    local -a missing=()
    for command_name in "$@"; do
        command -v "$command_name" >/dev/null 2>&1 || missing+=("$command_name")
    done
    if (( ${#missing[@]} )); then
        die 4 "Missing dependencies: ${missing[*]}"
    fi
}

require_regular_user() {
    (( EUID != 0 )) || die 3 'Run this installer as a regular user with sudo access.'
}

confirm() {
    local answer
    printf '%s [y/N] ' "$1" >&2
    if ! IFS= read -r answer; then
        return 1
    fi
    [[ $answer == [yY] ]]
}

# ---- core/distro.sh ----
detect_distro() {
    local release_file=${1:-/etc/os-release}
    local ID='' VERSION_ID='' VARIANT_ID='' PRETTY_NAME=''
    if [[ $# == 0 && ! -r $release_file ]]; then
        release_file=/usr/lib/os-release
    fi
    if [[ -r $release_file ]]; then
        # shellcheck disable=SC1090
        source "$release_file" || die 3 "Could not read $release_file."
    fi
    DISTRO_ID=${ID:-unknown}
    # These values are consumed by callers of detect_distro.
    # shellcheck disable=SC2034
    DISTRO_VERSION=${VERSION_ID:-unknown}
    # shellcheck disable=SC2034
    DISTRO_VARIANT=${VARIANT_ID:-unknown}
    # shellcheck disable=SC2034
    DISTRO_NAME=${PRETTY_NAME:-$DISTRO_ID}
    # shellcheck disable=SC2034
    ARCHITECTURE=$(uname -m)
}

# ---- core/packages.sh ----
select_package_manager() {
    case $DISTRO_ID in
        debian|ubuntu) PACKAGE_MANAGER=apt-get ;;
        fedora) PACKAGE_MANAGER=dnf ;;
        *) die 3 "Unsupported distribution for package management: $DISTRO_ID" ;;
    esac
    require_commands sudo "$PACKAGE_MANAGER"
}

update_package_index() {
    case $PACKAGE_MANAGER in
        apt-get) sudo apt-get update ;;
        dnf) sudo dnf makecache --refresh ;;
    esac
}

upgrade_packages() {
    case $PACKAGE_MANAGER in
        apt-get) sudo apt-get upgrade --no-remove -o APT::Get::Assume-Yes=false ;;
        dnf) sudo dnf upgrade --refresh --setopt=assumeyes=False ;;
    esac
}

install_packages() {
    case $PACKAGE_MANAGER in
        apt-get) sudo apt-get install --no-remove -o APT::Get::Assume-Yes=false "$@" ;;
        dnf) sudo dnf install --setopt=assumeyes=False "$@" ;;
    esac
}

# ---- core/backup.sh ----
# Copy one regular file to a private, uniquely named directory and print its path.
backup_file() {
    local original=$1 destination=$2 backup_dir backup_path
    if [[ ! -f $original || -L $original || ! -d $destination ]]; then
        log ERROR 'Backup needs a regular file and an existing destination directory.'
        return 1
    fi
    backup_dir=$(mktemp -d -- "${destination%/}/penguin-backup.XXXXXXXX") || return
    backup_path=$backup_dir/${original##*/}
    if ! cp -p -- "$original" "$backup_path"; then
        rm -f -- "$backup_path"
        rmdir -- "$backup_dir"
        return 1
    fi
    printf '%s\n' "$backup_path"
}

# ---- scripts/post-install/repositories.sh ----
repository_packages() {
    case $1 in
        docker) printf '%s\n' 'docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin' ;;
        tailscale) printf '%s\n' tailscale ;;
        vscode) printf '%s\n' code ;;
        mullvad) printf '%s\n' mullvad-browser ;;
        rpmfusion)
            if [[ ${selected[multimedia]+yes} ]]; then
                printf '%s ' gstreamer1-plugins-bad-freeworld gstreamer1-plugins-ugly
            fi
            if [[ ${selected[virtualization]+yes} ]]; then
                printf '%s ' VirtualBox akmod-VirtualBox
            fi
            printf '\n'
            ;;
    esac
}

rpmfusion_base_url() {
    printf 'https://download1.rpmfusion.org/%s/fedora/releases/%s/Everything/%s/os\n' \
        "$1" "$DISTRO_VERSION" "$ARCHITECTURE"
}

# Publish a new repository file atomically. Existing files are never replaced.
publish_repo_file() {
    local source_file=$1 target=$2 staged status=0
    if [[ -e $target || -L $target ]]; then
        die 3 "Existing configuration at $target. Review it before retrying."
    fi
    staged=$(sudo mktemp -- "${target%/*}/.penguin.XXXXXXXX")
    sudo install -m 0644 -- "$source_file" "$staged" &&
        sudo ln -T -- "$staged" "$target" || status=$?
    sudo rm -f -- "$staged"
    return "$status"
}

download_key() {
    curl -fsSL --proto '=https' --proto-redir '=https' --max-time 60 "$1" -o "$2"
}

# APT key material is embedded in Signed-By, keeping trust scoped to one source.
add_apt_repo() {
    local id=$1 url=$2 suite=$3 component=$4 key=$5 marker=${6:-$2}
    if grep -Fqs -- "$marker" /etc/apt/sources.list /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources; then
        log INFO "An APT source for $id already exists."
        return
    fi
    download_key "$key" "$repo_tmp/key"
    grep -Fxq -- '-----BEGIN PGP PUBLIC KEY BLOCK-----' "$repo_tmp/key" ||
        die 3 "Invalid OpenPGP key format for $id."
    {
        printf 'Types: deb\nURIs: %s\nSuites: %s\nComponents: %s\nArchitectures: amd64\nSigned-By:\n' \
            "$url" "$suite" "$component"
        sed -e 's/^\r$//' -e 's/^$/./' -e 's/^/ /' "$repo_tmp/key"
    } >"$repo_tmp/source"
    publish_repo_file "$repo_tmp/source" "/etc/apt/sources.list.d/penguin-$id.sources"
}

add_dnf_repo() {
    local id=$1 url=$2 key=$3 metadata_check=${4:-0}
    if grep -Fqx -- "[$id]" /etc/yum.repos.d/*.repo 2>/dev/null ||
        grep -Fqs -- "$url" /etc/yum.repos.d/*.repo 2>/dev/null; then
        log INFO "A DNF source for $id already exists."
        return
    fi
    {
        printf '[%s]\nname=%s\nbaseurl=%s\nenabled=1\ngpgcheck=1\ngpgkey=%s\n' "$id" "$id" "$url" "$key"
        if (( metadata_check )); then printf 'repo_gpgcheck=1\n'; fi
    } >"$repo_tmp/source"
    publish_repo_file "$repo_tmp/source" "/etc/yum.repos.d/penguin-$id.repo"
}

configure_rpmfusion() {
    local channel key key_dir=/usr/share/distribution-gpg-keys/rpmfusion
    # Obtain the RPM Fusion signing keys from Fedora's signed package.
    install_packages distribution-gpg-keys
    for channel in free nonfree; do
        key="$key_dir/RPM-GPG-KEY-rpmfusion-$channel-fedora-$DISTRO_VERSION"
        [[ -r $key ]] || die 4 "Missing RPM Fusion signing key: $key"
    done
    for channel in free nonfree; do
        key="file://$key_dir/RPM-GPG-KEY-rpmfusion-$channel-fedora-$DISTRO_VERSION"
        add_dnf_repo "rpmfusion-$channel" "$(rpmfusion_base_url "$channel")" "$key"
        add_dnf_repo "rpmfusion-$channel-updates" \
            "https://download1.rpmfusion.org/$channel/fedora/updates/$DISTRO_VERSION/$ARCHITECTURE" "$key"
    done
}

configure_repositories() (
    local repo_tmp suite
    require_commands mktemp grep sed
    if [[ $PACKAGE_MANAGER == apt-get ]]; then
        require_commands curl
    fi
    repo_tmp=$(mktemp -d)
    trap 'rm -rf -- "$repo_tmp"' EXIT

    if [[ $PACKAGE_MANAGER == apt-get ]]; then
        case $DISTRO_ID in
            debian) suite=trixie ;;
            ubuntu) suite=resolute ;;
        esac
        if [[ ${repos[docker]+yes} ]]; then
            add_apt_repo docker "https://download.docker.com/linux/$DISTRO_ID" "$suite" stable \
                "https://download.docker.com/linux/$DISTRO_ID/gpg"
        fi
        if [[ ${repos[tailscale]+yes} ]]; then
            add_apt_repo tailscale "https://pkgs.tailscale.com/stable/$DISTRO_ID" "$suite" main \
                "https://pkgs.tailscale.com/stable/$DISTRO_ID/$suite.asc"
        fi
        if [[ ${repos[vscode]+yes} ]]; then
            add_apt_repo vscode https://packages.microsoft.com/repos/code stable main \
                https://packages.microsoft.com/keys/microsoft.asc
        fi
        if [[ ${repos[mullvad]+yes} ]]; then
            add_apt_repo mullvad https://repository.mullvad.net/deb/stable stable main \
                https://repository.mullvad.net/deb/mullvad-keyring.asc
        fi
    else
        if [[ ${repos[rpmfusion]+yes} ]]; then configure_rpmfusion; fi
        if [[ ${repos[docker]+yes} ]]; then
            add_dnf_repo docker-ce-stable "https://download.docker.com/linux/fedora/$DISTRO_VERSION/$ARCHITECTURE/stable" \
                https://download.docker.com/linux/fedora/gpg
        fi
        if [[ ${repos[tailscale]+yes} ]]; then
            add_dnf_repo tailscale-stable "https://pkgs.tailscale.com/stable/fedora/$ARCHITECTURE" \
                https://pkgs.tailscale.com/stable/fedora/repo.gpg 1
        fi
        if [[ ${repos[vscode]+yes} ]]; then
            add_dnf_repo code https://packages.microsoft.com/yumrepos/vscode \
                https://packages.microsoft.com/keys/microsoft.asc
        fi
        if [[ ${repos[mullvad]+yes} ]]; then
            add_dnf_repo mullvad-stable https://repository.mullvad.net/rpm/stable/"$ARCHITECTURE" \
                https://repository.mullvad.net/rpm/mullvad-keyring.asc
        fi
    fi
)

install_user_flatpaks() {
    local remotes config backup_dir saved app installed
    local -a pending=()
    require_commands flatpak
    installed=$(flatpak list --user --app --columns=application)
    for app in "$@"; do
        if ! grep -Fxq -- "$app" <<< "$installed"; then pending+=("$app"); fi
    done
    if (( ${#pending[@]} == 0 )); then return 0; fi

    remotes=$(flatpak remotes --user --columns=name)
    if ! grep -Fxq flathub <<< "$remotes"; then
        config=${XDG_DATA_HOME:-$HOME/.local/share}/flatpak/repo/config
        if [[ -e $config || -L $config ]]; then
            backup_dir=${XDG_STATE_HOME:-$HOME/.local/state}/penguin-scripts/backups
            (umask 077; mkdir -p -- "$backup_dir")
            saved=$(backup_file "$config" "$backup_dir")
            log INFO "Flatpak configuration backed up at $saved"
        fi
        flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    fi
    flatpak install --user flathub "${pending[@]}"
}

# ---- scripts/post-install/post-install.sh ----
declare -A catalog
categories=(essential administration networking development security desktop multimedia virtualization containers flatpak)
flatpaks=(cc.arduino.IDE2 com.discordapp.Discord com.mattjakeman.ExtensionManager md.obsidian.Obsidian org.nickvision.tubeconverter)

post_usage() {
    cat <<'HELP'
Usage: ubuntu.sh [OPTIONS]

  --profile desktop|server|custom   Select a preset or choose categories
  --category NAME                   Add a custom category (repeatable)
  --repo NAME                       Opt into an integration (repeatable)
  --upgrade                         Include a system package upgrade
  --dry-run                         Print the plan without running installs
  -h, --help                        Show this help

Categories: essential, administration, networking, development, security,
            desktop, multimedia, virtualization, containers, flatpak
Integrations: docker, tailscale, vscode, mullvad, rpmfusion (Fedora only).
The flatpak category opts into Flathub for the current user.
With no profile or categories, the installer prompts for a profile.
Examples:
  ./ubuntu.sh --profile server --dry-run
  ./ubuntu.sh --category development --repo vscode
HELP
}

select_category() {
    local name=$1
    case $name in
        essential|administration|networking|development|security|desktop|multimedia|virtualization|containers|flatpak)
            selected[$name]=1 ;;
        *) die 2 "Unknown category: $name" ;;
    esac
}

select_repository() {
    local name=$1
    case $name in
        docker|tailscale|vscode|mullvad|rpmfusion) repos[$name]=1 ;;
        *) die 2 "Unknown repository: $name" ;;
    esac
}

post_install() {
    local target=$1 version=$2
    shift 2
    local profile='' dry_run=0 upgrade=0 name
    local -A selected=() repos=()
    local -a words=() packages=() chosen=()

    while (( $# )); do
        case $1 in
            -h|--help) post_usage; return ;;
            --dry-run) dry_run=1; shift ;;
            --upgrade) upgrade=1; shift ;;
            --profile|--category|--repo)
                if (( $# < 2 )) || [[ -z $2 || $2 == -* ]]; then
                    die 2 "Missing value for $1."
                fi
                case $1 in
                    --profile) profile=$2 ;;
                    --category) select_category "$2" ;;
                    --repo) select_repository "$2" ;;
                esac
                shift 2 ;;
            *) die 2 "Unknown installer option: $1" ;;
        esac
    done

    if [[ -z $profile && ${#selected[@]} != 0 ]]; then
        profile=custom
    fi
    if [[ -z $profile ]]; then
        printf 'Profile (desktop, server, custom; Enter to cancel): ' >&2
        IFS= read -r profile && [[ -n $profile ]] || return 0
    fi
    if [[ $profile != custom && ${#selected[@]} != 0 ]]; then
        die 2 'Use the custom profile to select categories individually.'
    fi
    case $profile in
        desktop)
            for name in essential administration networking development security desktop multimedia; do
                select_category "$name"
            done ;;
        server)
            for name in essential administration networking; do select_category "$name"; done
            [[ ! ${repos[vscode]+yes} && ! ${repos[mullvad]+yes} && ! ${repos[rpmfusion]+yes} ]] ||
                die 2 'The server profile does not allow graphical repository integrations.'
            ;;
        custom)
            if (( ${#selected[@]} == 0 )); then
                printf 'Categories: %s\n' "${categories[*]}" >&2
                printf 'Enter space-separated categories (Enter to cancel): ' >&2
                read -r -a words && (( ${#words[@]} )) || return 0
                for name in "${words[@]}"; do select_category "$name"; done
            fi ;;
        *) die 2 "Unknown profile: $profile" ;;
    esac

    require_commands uname
    detect_distro
    [[ $DISTRO_ID == "$target" && $DISTRO_VERSION == "$version" && $ARCHITECTURE == x86_64 ]] ||
        die 3 "This module targets $target $version on x86_64 only (detected $DISTRO_ID $DISTRO_VERSION $ARCHITECTURE)."
    if [[ ${repos[rpmfusion]+yes} ]]; then
        [[ $target == fedora ]] || die 2 'RPM Fusion is only available through the Fedora module.'
        [[ ${selected[multimedia]+yes} || ${selected[virtualization]+yes} ]] ||
            die 2 'RPM Fusion requires the multimedia or virtualization category.'
    fi
    for name in "${categories[@]}"; do
        [[ ${selected[$name]+yes} ]] || continue
        chosen+=("$name")
        if [[ $name == flatpak ]]; then
            packages+=(flatpak)
        else
            read -r -a words <<< "${catalog[$name]}"
            packages+=("${words[@]}")
        fi
    done

    printf 'Target: %s %s (%s)\nProfile: %s\nCategories: %s\n' \
        "$DISTRO_ID" "$DISTRO_VERSION" "$ARCHITECTURE" "$profile" "${chosen[*]}"
    for name in rpmfusion docker tailscale vscode mullvad; do
        [[ ${repos[$name]+yes} ]] || continue
        printf 'Opt-in repository: %s\n' "$name"
        if [[ $name == rpmfusion ]]; then
            printf 'RPM Fusion release: %s\n' "$(rpmfusion_base_url free)"
        fi
        read -r -a words <<< "$(repository_packages "$name")"
        packages+=("${words[@]}")
    done
    printf 'System packages: %s\n' "${packages[*]}"
    if [[ ${selected[flatpak]+yes} ]]; then
        printf 'User Flathub applications: %s\n' "${flatpaks[*]}"
    fi
    if (( upgrade )); then
        printf 'System upgrade: requested\n'
    fi
    if (( dry_run )); then
        printf 'Dry run: no changes made.\n'
        return
    fi

    require_regular_user
    confirm 'Refresh package metadata and apply this installation plan?' || { log INFO 'Installation canceled.'; return 0; }
    if (( upgrade )); then
        confirm 'Upgrade installed system packages as well?' ||
            { log INFO 'Installation canceled.'; return 0; }
    fi
    if [[ ${repos[rpmfusion]+yes} ]]; then
        confirm 'Enable RPM Fusion and add third-party codecs or drivers? Review conflicts before accepting the package transaction.' ||
            { log INFO 'Installation canceled.'; return 0; }
    fi
    select_package_manager
    sudo -v
    if (( ${#repos[@]} )); then
        configure_repositories
    fi
    update_package_index
    if (( upgrade )); then upgrade_packages; fi
    local -a install_options=()
    if [[ $profile == server ]]; then
        case $PACKAGE_MANAGER in
            apt-get) install_options+=(--no-install-recommends) ;;
            dnf) install_options+=(--setopt=install_weak_deps=False) ;;
        esac
    fi
    # Keep the package manager's transaction prompt enabled.
    install_packages "${install_options[@]}" "${packages[@]}"
    if [[ ${selected[flatpak]+yes} ]]; then
        install_user_flatpaks "${flatpaks[@]}"
    fi
}

# ---- scripts/post-install/ubuntu.sh ----
catalog=(
    [essential]='ca-certificates curl wget git unzip zip tree'
    [administration]='fastfetch rsync lsof plocate smartmontools btop htop inxi usbutils pciutils btrfs-compsize'
    [networking]='nmap ncat tcpdump traceroute mtr-tiny bind9-dnsutils whois ethtool net-tools iproute2 iputils-ping openssh-client wireshark-common'
    [development]='gh python3 python3-pip pipx nodejs npm gcc g++ make shellcheck flatpak-builder golang-go rustc cargo rust-clippy rustfmt gdal-bin dos2unix'
    [security]='gnupg fail2ban lynis'
    [desktop]='firefox keepassxc libreoffice transmission-gtk obs-studio wireshark'
    [multimedia]='ffmpeg vlc gstreamer1.0-libav gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly libimage-exiftool-perl'
    [virtualization]='virtualbox virtualbox-dkms virtualbox-qt'
    [containers]='podman podman-toolbox'
)
trap 'report_error "$?" "$LINENO"' ERR
post_install ubuntu 26.04 "$@"
