#!/usr/bin/env bash
set -Eeuo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/post-install.sh
source "$script_dir/post-install.sh"

catalog=(
    [essential]='ca-certificates curl wget2-wget git unzip zip tree'
    [administration]='fastfetch rsync lsof plocate smartmontools btop htop inxi usbutils pciutils compsize'
    [networking]='nmap nmap-ncat tcpdump traceroute mtr bind-utils whois ethtool net-tools iproute iputils openssh-clients wireshark-cli'
    [development]='gh python3 python3-pip pipx nodejs nodejs-npm gcc gcc-c++ make ShellCheck flatpak-builder golang rust cargo clippy rustfmt gdal dos2unix'
    [security]='gnupg2 fail2ban lynis'
    [desktop]='firefox keepassxc libreoffice transmission-gtk obs-studio gnome-shell-extension-dash-to-dock wireshark'
    [multimedia]='ffmpeg-free gstreamer1-plugin-libav perl-Image-ExifTool'
    [virtualization]='qemu-kvm libvirt'
    [containers]='podman toolbox'
)
trap 'report_error "$?" "$LINENO"' ERR
post_install fedora 45 "$@"
