#!/usr/bin/env bash
set -Eeuo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=../../core/common.sh
source "$script_dir/../../core/common.sh"
trap 'report_error "$?" "$LINENO"' ERR

(( $# == 0 )) || die 2 'This installer takes no arguments.'
require_regular_user
require_commands uname
detect_distro
if [[ $DISTRO_ID != fedora || $DISTRO_VARIANT != workstation || $DISTRO_VERSION != 45 ]]; then
    die 3 'This installer targets Fedora 45 Workstation only.'
fi
require_commands grep rpm tee
begin_install 'Fedora 45 Workstation'

step 'Update system and install repository tools'
upgrade_packages
install_packages dnf5-plugins curl
require_commands curl

step 'Enable RPM Fusion'
for channel in free nonfree; do
    if ! rpm -q "rpmfusion-${channel}-release" >/dev/null 2>&1; then
        install_packages "https://download1.rpmfusion.org/${channel}/fedora/rpmfusion-${channel}-release-${VERSION_ID}.noarch.rpm"
    fi
done

step 'Configure external repositories'
# Avoid adding another repository with an existing ID.
add_repo() {
    local id=$1 url=$2
    if ! grep -Fqx "[$id]" /etc/yum.repos.d/*.repo 2>/dev/null; then
        sudo dnf config-manager addrepo --from-repofile="$url"
    fi
}

add_repo docker-ce-stable https://download.docker.com/linux/fedora/docker-ce.repo
add_repo mullvad-stable https://repository.mullvad.net/rpm/stable/mullvad.repo
add_repo tailscale-stable https://pkgs.tailscale.com/stable/fedora/tailscale.repo

if ! grep -Fqx '[code]' /etc/yum.repos.d/*.repo 2>/dev/null; then
    sudo tee /etc/yum.repos.d/vscode.repo >/dev/null <<'REPO'
[code]
name=Visual Studio Code
baseurl=https://packages.microsoft.com/yumrepos/vscode
enabled=1
autorefresh=1
type=rpm-md
gpgcheck=1
gpgkey=https://packages.microsoft.com/keys/microsoft.asc
REPO
fi

step 'Networking tools'
install_packages nmap nmap-ncat tcpdump traceroute mtr bind-utils whois \
    ethtool net-tools iproute iputils curl wget2-wget openssh-clients \
    wireshark tailscale

step 'Development tools'
install_packages git gh python3 python3-pip pipx nodejs nodejs22-npm \
    gcc gcc-c++ make ShellCheck flatpak-builder golang rust cargo clippy rustfmt

step 'System utilities'
install_packages fastfetch btop htop inxi tree rsync lsof plocate \
    smartmontools perl-Image-ExifTool gdal dos2unix compsize zip unzip usbutils pciutils

step 'Multimedia codecs'
# DNF will ask for approval before replacing Fedora's limited FFmpeg build.
if rpm -q ffmpeg-free >/dev/null 2>&1; then
    sudo dnf swap ffmpeg-free ffmpeg --allowerasing
else
    install_packages ffmpeg
fi
install_packages gstreamer1-plugin-libav gstreamer1-plugins-bad-freeworld \
    gstreamer1-plugins-ugly

step 'Desktop applications and GNOME extension'
install_packages firefox mullvad-browser code VirtualBox akmod-VirtualBox \
    obs-studio keepassxc libreoffice vlc transmission-gtk \
    gnome-shell-extension-dash-to-dock

step 'Containers'
install_packages docker-ce docker-ce-cli containerd.io docker-buildx-plugin \
    docker-compose-plugin podman toolbox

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
    'Enable Dash to Dock through Extension Manager after logging in.' \
    'Docker and Tailscale services are not explicitly enabled by this script.' \
    'To start Docker: sudo systemctl enable --now docker' \
    'To start Tailscale: sudo systemctl enable --now tailscaled' \
    'To connect Tailscale: sudo tailscale up' \
    'VirtualBox may require Secure Boot module signing.'
