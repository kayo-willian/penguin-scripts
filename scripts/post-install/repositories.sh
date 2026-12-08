#!/usr/bin/env bash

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
