#!/usr/bin/env bash
# Penguin Setup - Personal Fedora Workstation post-installation script.
set -euo pipefail

if (( EUID == 0 )); then
    echo 'Run as a regular user, not as root.' >&2
    exit 1
fi

# shellcheck disable=SC1091
source /etc/os-release
if [[ ${ID:-} != fedora || ${VARIANT_ID:-} != workstation || ${VERSION_ID:-} != 45 ]]; then
    echo 'This initial version targets Fedora 45 Workstation only.' >&2
    exit 1
fi

step() { printf '\n==> %s\n' "$1"; }

read -r -p 'Apply Penguin Setup to this computer? [y/N] ' answer
[[ $answer == [yY] ]] || exit 0
sudo -v

step 'Update system and install repository tools'
sudo dnf upgrade --refresh
sudo dnf install dnf5-plugins curl

step 'Enable RPM Fusion'
for channel in free nonfree; do
    if ! rpm -q "rpmfusion-${channel}-release" >/dev/null 2>&1; then
        sudo dnf install "https://download1.rpmfusion.org/${channel}/fedora/rpmfusion-${channel}-release-${VERSION_ID}.noarch.rpm"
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
sudo dnf install nmap nmap-ncat tcpdump traceroute mtr bind-utils whois \
    ethtool net-tools iproute iputils curl wget2-wget openssh-clients \
    wireshark tailscale

step 'Development tools'
sudo dnf install git gh python3 python3-pip pipx nodejs nodejs22-npm \
    gcc gcc-c++ make ShellCheck flatpak-builder golang rust cargo clippy rustfmt

step 'System utilities'
sudo dnf install fastfetch btop htop inxi tree rsync lsof plocate \
    smartmontools perl-Image-ExifTool gdal dos2unix compsize zip unzip usbutils pciutils

step 'Multimedia codecs'
# DNF will ask for approval before replacing Fedora's limited FFmpeg build.
if rpm -q ffmpeg-free >/dev/null 2>&1; then
    sudo dnf swap ffmpeg-free ffmpeg --allowerasing
else
    sudo dnf install ffmpeg
fi
sudo dnf install gstreamer1-plugin-libav gstreamer1-plugins-bad-freeworld \
    gstreamer1-plugins-ugly

step 'Desktop applications and GNOME extension'
sudo dnf install firefox mullvad-browser code VirtualBox akmod-VirtualBox \
    obs-studio keepassxc libreoffice vlc transmission-gtk \
    gnome-shell-extension-dash-to-dock

step 'Containers'
sudo dnf install docker-ce docker-ce-cli containerd.io docker-buildx-plugin \
    docker-compose-plugin podman toolbox

step 'Flatpak applications'
sudo dnf install flatpak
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
