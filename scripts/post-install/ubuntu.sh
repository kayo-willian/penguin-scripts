#!/usr/bin/env bash
set -Eeuo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=../../core/common.sh
source "$script_dir/../../core/common.sh"
trap 'report_error "$?" "$LINENO"' ERR

(( $# == 0 )) || die 2 'This installer takes no arguments.'
require_regular_user
require_commands uname dpkg
detect_distro
if [[ $DISTRO_ID != ubuntu || $DISTRO_VERSION != 26.04 || $(dpkg --print-architecture) != amd64 ]]; then
    die 3 'This installer targets Ubuntu 26.04 LTS (amd64) only.'
fi
require_commands grep install mktemp tee rm
begin_install 'Ubuntu 26.04 LTS (amd64)'

step 'Update system and install repository tools'
update_package_index
upgrade_packages
install_packages ca-certificates curl gnupg software-properties-common
require_commands add-apt-repository curl gpg

step 'Enable Ubuntu repositories'
sudo add-apt-repository universe
sudo add-apt-repository multiverse

step 'Configure external repositories'
# Dedicated signing keys; never add them to the global APT trust store.
sudo install -d -m 0755 /etc/apt/keyrings /usr/share/keyrings
workdir=$(mktemp -d)
trap 'rm -rf -- "$workdir"' EXIT

# Do not duplicate repository definitions created by another installer.
repo_exists() {
    grep -Fqs "$1" /etc/apt/sources.list /etc/apt/sources.list.d/*.list \
        /etc/apt/sources.list.d/*.sources 2>/dev/null
}

if ! repo_exists 'download.docker.com/linux/ubuntu'; then
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o "$workdir/docker.asc"
    sudo install -m 0644 "$workdir/docker.asc" /etc/apt/keyrings/docker.asc
    sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<'REPO'
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: resolute
Components: stable
Architectures: amd64
Signed-By: /etc/apt/keyrings/docker.asc
REPO
fi

if ! repo_exists 'packages.microsoft.com/repos/code'; then
    curl -fsSL https://packages.microsoft.com/keys/microsoft.asc -o "$workdir/microsoft.asc"
    gpg --batch --dearmor --output "$workdir/microsoft.gpg" "$workdir/microsoft.asc"
    sudo install -m 0644 "$workdir/microsoft.gpg" /usr/share/keyrings/microsoft.gpg
    sudo tee /etc/apt/sources.list.d/vscode.sources >/dev/null <<'REPO'
Types: deb
URIs: https://packages.microsoft.com/repos/code
Suites: stable
Components: main
Architectures: amd64
Signed-By: /usr/share/keyrings/microsoft.gpg
REPO
fi

if ! repo_exists 'repository.mullvad.net/deb/stable'; then
    curl -fsSL https://repository.mullvad.net/deb/mullvad-keyring.asc -o "$workdir/mullvad.asc"
    sudo install -m 0644 "$workdir/mullvad.asc" /usr/share/keyrings/mullvad-keyring.asc
    printf '%s\n' 'deb [signed-by=/usr/share/keyrings/mullvad-keyring.asc arch=amd64] https://repository.mullvad.net/deb/stable stable main' \
        | sudo tee /etc/apt/sources.list.d/mullvad.list >/dev/null
fi

if ! repo_exists 'pkgs.tailscale.com/stable/ubuntu'; then
    curl -fsSL https://pkgs.tailscale.com/stable/ubuntu/resolute.noarmor.gpg -o "$workdir/tailscale.gpg"
    curl -fsSL https://pkgs.tailscale.com/stable/ubuntu/resolute.tailscale-keyring.list -o "$workdir/tailscale.list"
    sudo install -m 0644 "$workdir/tailscale.gpg" /usr/share/keyrings/tailscale-archive-keyring.gpg
    sudo install -m 0644 "$workdir/tailscale.list" /etc/apt/sources.list.d/tailscale.list
fi
update_package_index

step 'Networking tools'
install_packages nmap ncat tcpdump traceroute mtr-tiny dnsutils whois \
    ethtool net-tools iproute2 iputils-ping curl wget openssh-client \
    wireshark tailscale

step 'Development tools'
install_packages git gh python3 python3-pip pipx nodejs npm \
    gcc g++ make shellcheck flatpak-builder golang-go rustc cargo rust-clippy rustfmt

step 'System utilities'
install_packages fastfetch btop htop inxi tree rsync lsof plocate \
    smartmontools libimage-exiftool-perl gdal-bin dos2unix btrfs-compsize \
    zip unzip usbutils pciutils

step 'Multimedia codecs'
install_packages ffmpeg gstreamer1.0-libav gstreamer1.0-plugins-bad \
    gstreamer1.0-plugins-ugly

step 'Desktop applications'
install_packages mullvad-browser code virtualbox virtualbox-dkms virtualbox-qt \
    obs-studio keepassxc libreoffice vlc transmission-gtk snapd
if ! snap list firefox >/dev/null 2>&1; then
    sudo snap install firefox
fi
# Ubuntu Desktop already includes Ubuntu Dock, a Dash to Dock derivative.

step 'Containers'
# APT will abort rather than remove existing conflicting packages.
install_packages docker-ce docker-ce-cli containerd.io docker-buildx-plugin \
    docker-compose-plugin podman podman-toolbox

step 'Flatpak applications'
install_packages flatpak
sudo flatpak remote-add --system --if-not-exists flathub \
    https://dl.flathub.org/repo/flathub.flatpakrepo
sudo flatpak install --system flathub cc.arduino.IDE2 com.discordapp.Discord \
    com.mattjakeman.ExtensionManager md.obsidian.Obsidian \
    org.nickvision.tubeconverter

step 'Setup complete'
printf '%s\n' \
    'Log out or reboot if required by the installed packages.' \
    'Ubuntu Dock is retained; a separate Dash to Dock extension is not installed.' \
    'Docker and Tailscale packages may start their services during installation.' \
    'To connect Tailscale: sudo tailscale up' \
    'VirtualBox may require Secure Boot module signing.' \
    'Ubuntu package availability and full installation have not been tested on a clean system.'
