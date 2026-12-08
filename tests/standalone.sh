#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
count=0
while IFS= read -r -d '' script; do
    cp -- "$script" "$tmp/isolated.sh"
    chmod +x "$tmp/isolated.sh"
    bash -n "$tmp/isolated.sh"
    (cd "$tmp"; ./isolated.sh --help >/dev/null)
    count=$((count + 1))
done < <(find "$root/standalone" -type f -name '*.sh' -print0)
[[ $count -eq 28 ]]
# Only test package plans on supported release targets.
# shellcheck disable=SC1091
source /etc/os-release
if [[ $(uname -m) == x86_64 ]]; then
    case "${ID:-}:${VERSION_ID:-}" in
        debian:13|ubuntu:26.04|fedora:45)
            cp -- "$root/standalone/post-install/$ID.sh" "$tmp/isolated.sh"
            (cd "$tmp"; ./isolated.sh --profile server --dry-run | grep -F 'Dry run: no changes made.')
            while IFS= read -r -d '' script; do
                cp -- "$script" "$tmp/isolated.sh"
                (cd "$tmp"; ./isolated.sh --dry-run | grep -F 'Dry run: no changes made.')
            done < <(find "$root/standalone/services" "$root/standalone/monitoring" -type f -name '*.sh' -print0)
            for script in networking/wireguard.sh networking/tailscale.sh security/fail2ban.sh; do
                cp -- "$root/standalone/$script" "$tmp/isolated.sh"
                (cd "$tmp"; ./isolated.sh --dry-run | grep -F 'Dry run: no changes made.')
            done
            cp -- "$root/standalone/security/firewall.sh" "$tmp/isolated.sh"
            (cd "$tmp"; ./isolated.sh --dry-run install nftables | grep -F 'Dry run: no changes made.')
            ;;
    esac
fi
printf 'Standalone smoke checks passed for %s files.\n' "$count"
