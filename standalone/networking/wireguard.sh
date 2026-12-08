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

# ---- core/module.sh ----
dry_run=0

arity() {
    local expected=$1
    shift
    (( $# == expected )) || die 2 'Wrong number of arguments. Use --help.'
}

show_command() {
    printf '  '
    printf '%q ' "$@"
    printf '\n'
}

plan() {
    local message=$1
    shift
    if (( dry_run )); then
        printf '%s\n' "$message"
        if (( $# )); then show_command "$@"; fi
        printf 'Dry run: no changes made.\n'
        exit 0
    fi
    if (( $# )); then show_command "$@" >&2; fi
    if ! confirm "$message"; then
        log INFO 'Canceled.'
        exit 0
    fi
}

admin() {
    # SSH login sessions may omit the standard administrative directories.
    local PATH=$PATH:/usr/sbin:/sbin
    require_commands "$1"
    if (( EUID == 0 )); then
        "$@"
    else
        require_commands sudo
        sudo -- "$@"
    fi
}

mutate() {
    local message=$1
    shift
    plan "$message" "$@"
    admin "$@"
}

read_command() {
    require_commands "$1"
    "$@"
}

package_backend() {
    case $DISTRO_ID in
        ubuntu|debian) PACKAGE_MANAGER=apt-get ;;
        fedora) PACKAGE_MANAGER=dnf ;;
        *) die 3 "No package backend for $DISTRO_ID." ;;
    esac
}

package_install_plan() {
    package_backend
    plan 'Install packages using configured repositories?' "$PACKAGE_MANAGER" install "$@"
    select_package_manager
    update_package_index
    install_packages "$@"
}

validate_package() {
    [[ $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9+._-]*$ ]] || die 2 "Invalid package: $1"
}

validate_account() {
    [[ $1 =~ ^[a-z_][a-z0-9_-]{0,30}$ ]] || die 2 "Invalid account or group: $1"
}

validate_service() {
    [[ $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9_.@:-]*\.service$ ]] || die 2 "Expected a systemd .service unit: $1"
}

validate_positive() {
    [[ $1 =~ ^[1-9][0-9]{0,8}$ ]] || die 2 "Expected a positive integer: $1"
}

# Store privileged configuration and state under a root-only directory.
admin_backup_dir() {
    admin mkdir -p -m 0700 -- /var/backups/penguin-scripts
    admin mktemp -d -- /var/backups/penguin-scripts/backup.XXXXXXXX
}

admin_backup() {
    local target=$1 destination
    if ! admin test -e "$target" && ! admin test -L "$target"; then return 0; fi
    [[ $target == /* ]] || die 2 'Expected an absolute backup path.'
    destination=$(admin_backup_dir)
    admin cp -a -- "$target" "$destination/"
    log INFO "Backup saved at $destination"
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

standalone_target() {
    detect_distro
    case "$DISTRO_ID:$DISTRO_VERSION:$ARCHITECTURE" in
        debian:13:x86_64|ubuntu:26.04:x86_64|fedora:45:x86_64) ;;
        *) die 3 "Unsupported target: $DISTRO_ID $DISTRO_VERSION $ARCHITECTURE (Debian 13, Ubuntu 26.04, Fedora 45 x86_64 only)." ;;
    esac
}
args=()
if [[ ${1:-} == --dry-run ]]; then args+=(--dry-run); shift; fi
if [[ ${1:-} == --help || ${1:-} == -h ]]; then
    printf '%s\n' 'Usage: wireguard.sh [--dry-run] [ACTION] [ARGS]' 'Actions: install, status, up IFACE, down IFACE' 'Default: install (confirmation required).'
    exit 0
fi
standalone_target
chosen=${1:-install}
if (( $# )); then shift; fi
case $chosen in install|status|up|down) ;; *) die 2 'Unknown action. Use --help.' ;; esac
set -- "${args[@]}" "wireguard-$chosen" "$@"

# ---- scripts/networking/manage.sh ----
trap 'report_error "$?" "$LINENO"' ERR

ipv4_literal() {
    local octet
    local -a octets
    [[ $1 =~ ^(0|[1-9][0-9]{0,2})(\.(0|[1-9][0-9]{0,2})){3}$ ]] || return 1
    IFS=. read -r -a octets <<< "$1"
    for octet in "${octets[@]}"; do (( octet <= 255 )) || return 1; done
}

ip_literal() {
    ipv4_literal "$1" || [[ $1 == *:* && $1 =~ ^[0-9A-Fa-f:.]+$ ]]
}

profile_change() {
    local uuid=$1 file listing line
    shift
    local -a command=(nmcli connection modify uuid "$uuid" "$@")
    [[ $uuid =~ ^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$ ]] ||
        die 2 'Provide a NetworkManager profile UUID.'
    plan 'Back up and edit this persistent NetworkManager profile without activating it?' "${command[@]}"
    listing=$(read_command nmcli --terse --escape no --fields UUID,FILENAME connection show)
    file=''
    while IFS= read -r line; do
        if [[ ${line%%:*} == "$uuid" ]]; then file=${line#*:}; break; fi
    done <<< "$listing"
    [[ $file == /etc/NetworkManager/system-connections/* && ${file#/etc/NetworkManager/system-connections/} != */* ]] ||
        die 3 'The profile must be stored in /etc/NetworkManager/system-connections.'
    admin_backup "$file"
    admin "${command[@]}"
}

if [[ ${1:-} == --dry-run ]]; then dry_run=1; shift; fi
action=${1:---help}
if (( $# )); then shift; fi
case $action in
    --help|-h)
        cat <<'HELP'
Usage: penguin.sh --run network [--dry-run] ACTION [ARGS]

  interfaces | profiles | routes | dns-status
  static-ip UUID IPV4/CIDR [GATEWAY] | dhcp UUID
  dns UUID 4|6 ADDRESS[,ADDRESS...] | route-add UUID IPV4/CIDR GATEWAY
  vlan PARENT DEVICE VLAN_ID
  diagnose HOST
  wireguard-install | wireguard-status | wireguard-up IFACE | wireguard-down IFACE
  tailscale-install | tailscale-status | tailscale-up | tailscale-down

Persistent IP, DNS, route and VLAN operations require NetworkManager.
Profile edits are staged for the next activation. Use nmcli to apply them.
HELP
        ;;
    interfaces) arity 0 "$@"; read_command ip -brief address show ;;
    profiles) arity 0 "$@"; read_command nmcli --fields NAME,UUID,TYPE,DEVICE connection show ;;
    routes) arity 0 "$@"; read_command ip -4 route show; read_command ip -6 route show ;;
    dns-status)
        arity 0 "$@"
        if command -v resolvectl >/dev/null && resolvectl status; then exit 0; fi
        cat /etc/resolv.conf ;;
    static-ip|route-add)
        (( $# == 2 || $# == 3 )) || die 2 'Specify a profile UUID and IPv4 CIDR, plus a gateway for a route.'
        address=${2%/*} prefix=${2##*/}
        if ! ipv4_literal "$address" || [[ ! $prefix =~ ^([0-9]|[12][0-9]|3[0-2])$ ]]; then
            die 2 'Expected an IPv4 CIDR.'
        fi
        if (( $# == 3 )); then
            ipv4_literal "$3" || die 2 'Expected an IPv4 gateway.'
        fi
        if [[ $action == route-add ]]; then
            arity 3 "$@"
            profile_change "$1" +ipv4.routes "$2 $3"
        else
            profile_change "$1" ipv4.method manual ipv4.addresses "$2" ipv4.gateway "${3:-}"
        fi ;;
    dhcp) arity 1 "$@"; profile_change "$1" ipv4.method auto ipv4.addresses '' ipv4.gateway '' ;;
    dns)
        arity 3 "$@"
        [[ $2 == 4 || $2 == 6 ]] || die 2 'Specify address family 4 or 6.'
        [[ -n $3 && $3 != ,* && $3 != *, && $3 != *,,* ]] || die 2 'Expected one or more IP addresses.'
        IFS=, read -r -a addresses <<< "$3"
        for address in "${addresses[@]}"; do
            ip_literal "$address" || die 2 "Invalid DNS address: $address"
            if [[ $2 == 4 && $address == *:* || $2 == 6 && $address != *:* ]]; then
                die 2 'DNS address does not match the selected family.'
            fi
        done
        profile_change "$1" "ipv$2.dns" "$3" "ipv$2.ignore-auto-dns" yes ;;
    vlan)
        arity 3 "$@"
        [[ $1 =~ ^[[:alnum:]][[:alnum:]_.-]{0,14}$ && $2 =~ ^[[:alnum:]][[:alnum:]_.-]{0,14}$ && $1 != "$2" ]] ||
            die 2 'Expected two distinct interface names (up to 15 characters).'
        if [[ ! $3 =~ ^[1-9][0-9]{0,3}$ ]] || (( $3 > 4094 )); then
            die 2 'VLAN ID must be 1–4094.'
        fi
        command=(nmcli connection add type vlan con-name "penguin-$2" ifname "$2" dev "$1" id "$3" connection.autoconnect no)
        plan 'Create a VLAN profile with autoconnect disabled?' "${command[@]}"
        existing=$(read_command nmcli --terse --fields NAME connection show)
        if grep -Fxq -- "penguin-$2" <<< "$existing"; then die 3 "Profile penguin-$2 already exists."; fi
        admin "${command[@]}" ;;
    diagnose)
        arity 1 "$@"
        [[ $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9.:-]*$ || ( $1 == *:* && $1 =~ ^[0-9a-fA-F:.]+$ ) ]] ||
            die 2 'Expected a hostname or IP address.'
        read_command timeout 10s getent ahosts "$1"
        read_command ping -c 3 -W 2 -- "$1" ;;
    wireguard-install) arity 0 "$@"; detect_distro; package_install_plan wireguard-tools ;;
    wireguard-status) arity 0 "$@"; if (( dry_run )); then show_command wg show; else admin wg show; fi ;;
    wireguard-up|wireguard-down)
        arity 1 "$@"; [[ $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,14}$ ]] || die 2 'Invalid WireGuard interface.'
        mutate 'Change WireGuard tunnel state using the system configuration?' wg-quick "${action#wireguard-}" "$1" ;;
    tailscale-install)
        arity 0 "$@"; detect_distro; package_backend
        if [[ $DISTRO_ID == fedora ]]; then package_install_plan tailscale; exit; fi
        plan 'Add the signed Tailscale APT source and install Tailscale?' "$PACKAGE_MANAGER" install tailscale
        select_package_manager
        declare -A repos=([tailscale]=1)
        configure_repositories
        update_package_index
        install_packages tailscale ;;
    tailscale-status) arity 0 "$@"; read_command tailscale status ;;
    tailscale-up)
        arity 0 "$@"
        mutate 'Connect this machine to Tailscale without accepting DNS settings or subnet routes?' \
            tailscale up --accept-dns=false --accept-routes=false ;;
    tailscale-down) arity 0 "$@"; mutate 'Disconnect this machine from Tailscale?' tailscale down ;;
    *) die 2 "Unknown networking action: $action" ;;
esac
