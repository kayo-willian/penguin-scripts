#!/usr/bin/env bash
set -Eeuo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/post-install.sh
source "$script_dir/post-install.sh"

catalog=(
    [essential]='ca-certificates curl wget git unzip zip tree'
    [administration]='rsync lsof plocate smartmontools btop htop inxi usbutils pciutils'
    [networking]='nmap ncat tcpdump traceroute mtr-tiny bind9-dnsutils whois ethtool net-tools iproute2 iputils-ping openssh-client'
    [development]='gh python3 python3-pip pipx nodejs npm gcc g++ make shellcheck flatpak-builder golang-go rustc cargo rust-clippy rustfmt gdal-bin dos2unix'
    [security]='gnupg fail2ban lynis'
    [desktop]='firefox-esr keepassxc libreoffice transmission-gtk obs-studio'
    [multimedia]='ffmpeg vlc gstreamer1.0-libav gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly libimage-exiftool-perl'
    [virtualization]='qemu-system-x86 libvirt-clients libvirt-daemon-system'
    [containers]='podman'
)
trap 'report_error "$?" "$LINENO"' ERR
post_install debian 13 "$@"
