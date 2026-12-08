#!/usr/bin/env bash
set -Eeuo pipefail

dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/../../core/module.sh
source "$dir/../../core/module.sh"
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
        # shellcheck source=SCRIPTDIR/../post-install/repositories.sh
        source "$dir/../post-install/repositories.sh"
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
