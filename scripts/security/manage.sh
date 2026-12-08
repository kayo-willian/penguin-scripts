#!/usr/bin/env bash
set -Eeuo pipefail

dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/../../core/module.sh
source "$dir/../../core/module.sh"
trap 'report_error "$?" "$LINENO"' ERR

port_rule() {
    [[ $1 =~ ^([1-9][0-9]{0,4})/(tcp|udp)$ && ${BASH_REMATCH[1]} -le 65535 ]] ||
        die 2 'Expected PORT/tcp or PORT/udp with port in 1–65535.'
}

check_sshd() {
    local settings directive failed=0
    admin sshd -t || return
    settings=$(admin sshd -T) || return
    for directive in permitrootlogin permitemptypasswords x11forwarding; do
        if ! grep -Eixq "${directive}[[:blank:]]+no" <<< "$settings"; then
            log ERROR "Expected $directive no. Review earlier OpenSSH settings."
            grep -Ei "^${directive}[[:blank:]]+" <<< "$settings" >&2 || true
            failed=1
        fi
    done
    return "$failed"
}

write_dropin() (
    local target=$1 contents=$2 check=$3 parent stage saved=''
    parent=${target%/*}
    admin test -d "$parent" || die 3 "Expected configuration directory: $parent"
    if admin test -L "$target"; then die 3 "Refusing to replace symlink: $target"; fi
    if admin test -e "$target"; then
        admin test -f "$target" || die 3 "Expected a regular configuration file: $target"
        saved=$(admin_backup_dir)
        admin cp -a -- "$target" "$saved/original"
        log INFO "Previous configuration saved in $saved"
    fi

    stage=$(admin mktemp -- "$parent/.penguin.XXXXXXXX")
    trap 'admin rm -f -- "$stage"' EXIT
    printf '%s\n' "$contents" | admin tee "$stage" >/dev/null
    admin chmod 0644 -- "$stage"
    admin mv -T -- "$stage" "$target"
    if ! "$check"; then
        if [[ -n $saved ]]; then
            admin cp -a -- "$saved/original" "$stage"
            admin mv -T -- "$stage" "$target"
        else
            admin rm -f -- "$target"
        fi
        die 3 'Validation failed. The previous configuration was restored.'
    fi
)

fail2ban_check() { admin fail2ban-client -t; }

if [[ ${1:-} == --dry-run ]]; then dry_run=1; shift; fi
action=${1:---help}
if (( $# )); then shift; fi
case $action in
    --help|-h)
        cat <<'HELP'
Usage: penguin.sh --run security [--dry-run] ACTION [ARGS]

  install nftables|firewalld|ufw|fail2ban|updates
  nft-status | nft-apply ABSOLUTE_RULESET
  firewalld-status | firewalld-port ZONE PORT/PROTOCOL add|remove
  ufw-status | ufw-port allow|deny PORT/PROTOCOL
  ssh-audit | ssh-harden | fail2ban-status | fail2ban-ssh
  audit-permissions DIRECTORY | audit-ports | audit-services
  security-updates

Choose one firewall manager. Package installation can start services.
firewalld changes are permanent only, while ufw rules can take effect immediately.
SSH and Fail2ban changes are validated and left for an operator to activate.
HELP
        ;;
    install)
        arity 1 "$@"; detect_distro; package_backend
        case $1 in
            nftables|firewalld|ufw|fail2ban) package_install_plan "$1" ;;
            updates)
                if [[ $PACKAGE_MANAGER == apt-get ]]; then
                    package_install_plan unattended-upgrades
                else
                    package_install_plan dnf5-plugin-automatic
                fi ;;
            *) die 2 'Unknown security tool.' ;;
        esac ;;
    nft-status|ufw-status|fail2ban-status|ssh-audit)
        arity 0 "$@"
        case $action in
            nft-status) command=(nft list ruleset) ;;
            ufw-status) command=(ufw status verbose) ;;
            fail2ban-status) command=(fail2ban-client status) ;;
            ssh-audit) command=(sshd -T) ;;
        esac
        if (( dry_run )); then show_command "${command[@]}"; else admin "${command[@]}"; fi ;;
    nft-apply)
        arity 1 "$@"
        [[ $1 == /* && -f $1 ]] || die 2 'Expected an absolute path to a ruleset file.'
        plan 'Validate and apply this nftables batch to the running firewall? It may affect connectivity.' nft -f "$1"
        admin nft --check --file "$1"
        saved=$(admin_backup_dir)
        admin nft list ruleset | admin tee "$saved/nftables.nft" >/dev/null
        log INFO "Previous ruleset saved in $saved"
        admin nft --file "$1" ;;
    firewalld-status) arity 0 "$@"; read_command firewall-cmd --list-all-zones ;;
    firewalld-port)
        arity 3 "$@"; port_rule "$2"
        [[ $1 =~ ^[a-zA-Z0-9_-]+$ && ( $3 == add || $3 == remove ) ]] ||
            die 2 'Specify a zone, a port and add or remove.'
        command=(firewall-cmd --permanent "--zone=$1" "--$3-port=$2")
        plan 'Edit this permanent firewalld zone without reloading the firewall?' "${command[@]}"
        admin_backup /etc/firewalld
        admin "${command[@]}" ;;
    ufw-port)
        arity 2 "$@"; port_rule "$2"
        [[ $1 == allow || $1 == deny ]] || die 2 'Specify allow or deny.'
        plan 'Change this UFW rule? An active firewall can apply it immediately.' ufw "$@"
        admin_backup /etc/ufw
        admin ufw "$@" ;;
    ssh-harden)
        arity 0 "$@"
        target=/etc/ssh/sshd_config.d/00-00-penguin-hardening.conf
        plan 'Stage SSH hardening, disabling root login, empty passwords and X11 forwarding?' "$target"
        admin sshd -t
        write_dropin "$target" $'PermitRootLogin no\nPermitEmptyPasswords no\nX11Forwarding no' check_sshd ;;
    fail2ban-ssh)
        arity 0 "$@"
        target=/etc/fail2ban/jail.d/90-penguin-sshd.local
        plan 'Stage an SSH jail using the systemd journal?' "$target"
        admin fail2ban-client -t
        write_dropin "$target" $'[sshd]\nenabled = true\nbackend = systemd' fail2ban_check ;;
    audit-permissions)
        arity 1 "$@"
        [[ -d $1 ]] || die 2 'Expected a directory to audit.'
        read_command find "$(realpath -- "$1")" -xdev -type f \
            \( -perm -4000 -o -perm -2000 -o -perm -0002 \) -printf '%m %u:%g %p\n' ;;
    audit-ports) arity 0 "$@"; read_command ss -lntup ;;
    audit-services) arity 0 "$@"; read_command systemctl --no-pager list-units --type=service --state=running ;;
    security-updates)
        arity 0 "$@"; detect_distro; package_backend
        if [[ $PACKAGE_MANAGER == apt-get ]]; then
            plan 'Refresh APT metadata and apply the configured unattended-upgrades policy?' unattended-upgrade
            select_package_manager
            update_package_index
            admin unattended-upgrade
        else
            mutate 'Apply Fedora security advisories through DNF?' dnf upgrade --refresh --security --setopt=assumeyes=False
        fi ;;
    *) die 2 "Unknown security action: $action" ;;
esac
