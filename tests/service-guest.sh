#!/usr/bin/env bash
set -euo pipefail

[[ ${PENGUIN_DISPOSABLE_VM:-} == 1 && $# == 2 ]] || {
    printf 'Run this only in a disposable service test VM.\n' >&2
    exit 2
}
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"
if ! systemd-detect-virt --vm --quiet; then
    printf 'Expected a virtual machine.\n' >&2
    exit 2
fi
if (( EUID == 0 )); then
    printf 'Expected the unprivileged test user.\n' >&2
    exit 2
fi
distro=$1 profile=$2
case $distro in
    debian|ubuntu|fedora) ;;
    *) exit 2 ;;
esac
case $profile in
    server|desktop)
        # Package-manager confirmations are allowed only in a throwaway VM.
        ./penguin.sh --run "$distro" --profile "$profile" < <(yes y)
        ./penguin.sh --run "$distro" --category essential --dry-run
        exit 0 ;;
    smoke) ;;
    *) exit 2 ;;
esac

./penguin.sh --run "$distro" --profile server --dry-run
./penguin.sh --run "$distro" --profile desktop --dry-run
./penguin.sh --run services check openssh
./penguin.sh --run services status openssh

./penguin.sh --run services install nginx < <(yes y)
if ! command -v curl >/dev/null; then
    ./penguin.sh --run admin package-install curl < <(yes y)
fi
./penguin.sh --run services check nginx
printf 'y\n' | ./penguin.sh --run services start nginx
./penguin.sh --run services status nginx
curl --noproxy '*' --fail --silent --show-error --max-time 10 http://127.0.0.1/ >/dev/null
printf 'y\n' | ./penguin.sh --run services stop nginx
if systemctl is-active --quiet nginx.service; then
    printf 'Nginx still running after stop.\n' >&2
    exit 1
fi

# Stage hardening and verify backup/recovery without reloading the SSH daemon.
dropin=/etc/ssh/sshd_config.d/00-00-penguin-hardening.conf
if sudo test -e "$dropin"; then
    printf 'Expected a guest with no Penguin SSH configuration.\n' >&2
    exit 1
fi
printf 'y\n' | ./penguin.sh --run security ssh-harden
printf 'y\n' | ./penguin.sh --run security ssh-harden
saved=$(sudo find /var/backups/penguin-scripts -type f -name original -print -quit)
[[ -n $saved && $(sudo cat "$saved") == "$(sudo cat "$dropin")" ]]
sudo cp -a -- "$saved" "$dropin"
./penguin.sh --run services check openssh
sudo rm -- "$dropin"
./penguin.sh --run services check openssh
