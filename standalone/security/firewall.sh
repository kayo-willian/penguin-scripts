#!/usr/bin/env bash
# Penguin Scripts — generated standalone file; see tools/generate-standalone.mjs.
# MIT License
#
# Copyright (c) 2026 Kayo
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
set -Eeuo pipefail

# ---- core/logging.sh ----
log() {
    local level=$1
    shift
    printf '[%s] [%s] %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$level" "$*" >&2
}

step() { log INFO "$@"; }

die() {
    local status=$1
    shift
    log ERROR "$@"
    exit "$status"
}

report_error() {
    log ERROR "${0##*/}: line $2 failed (exit $1)."
}

# ---- core/validation.sh ----
require_commands() {
    local command_name
    local -a missing=()
    for command_name in "$@"; do
        command -v "$command_name" >/dev/null 2>&1 || missing+=("$command_name")
    done
    if (( ${#missing[@]} )); then
        die 4 "Missing dependencies: ${missing[*]}"
    fi
}

require_regular_user() {
    (( EUID != 0 )) || die 3 'Run this installer as a regular user with sudo access.'
}

confirm() {
    local answer
    printf '%s [y/N] ' "$1" >&2
    if ! IFS= read -r answer; then
        return 1
    fi
    [[ $answer == [yY] ]]
}

# ---- core/distro.sh ----
detect_distro() {
    local release_file=${1:-/etc/os-release}
    local ID='' VERSION_ID='' VARIANT_ID='' PRETTY_NAME=''
    if [[ $# == 0 && ! -r $release_file ]]; then
        release_file=/usr/lib/os-release
    fi
    if [[ -r $release_file ]]; then
        # shellcheck disable=SC1090
        source "$release_file" || die 3 "Could not read $release_file."
    fi
    DISTRO_ID=${ID:-unknown}
    # These values are consumed by callers of detect_distro.
    # shellcheck disable=SC2034
    DISTRO_VERSION=${VERSION_ID:-unknown}
    # shellcheck disable=SC2034
    DISTRO_VARIANT=${VARIANT_ID:-unknown}
    # shellcheck disable=SC2034
    DISTRO_NAME=${PRETTY_NAME:-$DISTRO_ID}
    # shellcheck disable=SC2034
    ARCHITECTURE=$(uname -m)
}

# ---- core/packages.sh ----
select_package_manager() {
    case $DISTRO_ID in
        debian|ubuntu) PACKAGE_MANAGER=apt-get ;;
        fedora) PACKAGE_MANAGER=dnf ;;
        *) die 3 "Unsupported distribution for package management: $DISTRO_ID" ;;
    esac
    require_commands sudo "$PACKAGE_MANAGER"
}

update_package_index() {
    case $PACKAGE_MANAGER in
        apt-get) sudo apt-get update ;;
        dnf) sudo dnf makecache --refresh ;;
    esac
}

upgrade_packages() {
    case $PACKAGE_MANAGER in
        apt-get) sudo apt-get upgrade --no-remove -o APT::Get::Assume-Yes=false ;;
        dnf) sudo dnf upgrade --refresh --setopt=assumeyes=False ;;
    esac
}

install_packages() {
    case $PACKAGE_MANAGER in
        apt-get) sudo apt-get install --no-remove -o APT::Get::Assume-Yes=false "$@" ;;
        dnf) sudo dnf install --setopt=assumeyes=False "$@" ;;
    esac
}

# ---- core/backup.sh ----
# Copy one regular file to a private, uniquely named directory and print its path.
backup_file() {
    local original=$1 destination=$2 backup_dir backup_path
    if [[ ! -f $original || -L $original || ! -d $destination ]]; then
        log ERROR 'Backup needs a regular file and an existing destination directory.'
        return 1
    fi
    backup_dir=$(mktemp -d -- "${destination%/}/penguin-backup.XXXXXXXX") || return
    backup_path=$backup_dir/${original##*/}
    if ! cp -p -- "$original" "$backup_path"; then
        rm -f -- "$backup_path"
        rmdir -- "$backup_dir"
        return 1
    fi
    printf '%s\n' "$backup_path"
}

# ---- core/module.sh ----
dry_run=0

arity() {
    local expected=$1
    shift
    (( $# == expected )) || die 2 'Wrong number of arguments. Use --help.'
}

show_command() {
    printf '  '
    printf '%q ' "$@"
    printf '\n'
}

plan() {
    local message=$1
    shift
    if (( dry_run )); then
        printf '%s\n' "$message"
        if (( $# )); then show_command "$@"; fi
        printf 'Dry run: no changes made.\n'
        exit 0
    fi
    if (( $# )); then show_command "$@" >&2; fi
    if ! confirm "$message"; then
        log INFO 'Canceled.'
        exit 0
    fi
}

admin() {
    # SSH login sessions may omit the standard administrative directories.
    local PATH=$PATH:/usr/sbin:/sbin
    require_commands "$1"
    if (( EUID == 0 )); then
        "$@"
    else
        require_commands sudo
        sudo -- "$@"
    fi
}

mutate() {
    local message=$1
    shift
    plan "$message" "$@"
    admin "$@"
}

read_command() {
    require_commands "$1"
    "$@"
}

package_backend() {
    case $DISTRO_ID in
        ubuntu|debian) PACKAGE_MANAGER=apt-get ;;
        fedora) PACKAGE_MANAGER=dnf ;;
        *) die 3 "No package backend for $DISTRO_ID." ;;
    esac
}

package_install_plan() {
    package_backend
    plan 'Install packages using configured repositories?' "$PACKAGE_MANAGER" install "$@"
    select_package_manager
    update_package_index
    install_packages "$@"
}

validate_package() {
    [[ $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9+._-]*$ ]] || die 2 "Invalid package: $1"
}

validate_account() {
    [[ $1 =~ ^[a-z_][a-z0-9_-]{0,30}$ ]] || die 2 "Invalid account or group: $1"
}

validate_service() {
    [[ $1 =~ ^[a-zA-Z0-9][a-zA-Z0-9_.@:-]*\.service$ ]] || die 2 "Expected a systemd .service unit: $1"
}

validate_positive() {
    [[ $1 =~ ^[1-9][0-9]{0,8}$ ]] || die 2 "Expected a positive integer: $1"
}

# Store privileged configuration and state under a root-only directory.
admin_backup_dir() {
    admin mkdir -p -m 0700 -- /var/backups/penguin-scripts
    admin mktemp -d -- /var/backups/penguin-scripts/backup.XXXXXXXX
}

admin_backup() {
    local target=$1 destination
    if ! admin test -e "$target" && ! admin test -L "$target"; then return 0; fi
    [[ $target == /* ]] || die 2 'Expected an absolute backup path.'
    destination=$(admin_backup_dir)
    admin cp -a -- "$target" "$destination/"
    log INFO "Backup saved at $destination"
}

standalone_target() {
    detect_distro
    case "$DISTRO_ID:$DISTRO_VERSION:$ARCHITECTURE" in
        debian:13:x86_64|ubuntu:26.04:x86_64|fedora:45:x86_64) ;;
        *) die 3 "Unsupported target: $DISTRO_ID $DISTRO_VERSION $ARCHITECTURE (Debian 13, Ubuntu 26.04, Fedora 45 x86_64 only)." ;;
    esac
}
args=()
if [[ ${1:-} == --dry-run ]]; then args+=(--dry-run); shift; fi
if [[ ${1:---help} == --help || ${1:-} == -h ]]; then
    printf '%s\n' 'Usage: firewall.sh [--dry-run] ACTION [ARGS]' 'install nftables|firewalld|ufw' 'nft-status | nft-apply ABSOLUTE_RULESET' 'firewalld-status | firewalld-port ZONE PORT/PROTOCOL add|remove' 'ufw-status | ufw-port allow|deny PORT/PROTOCOL' 'Choose one firewall manager. Changes may interrupt connectivity.'
    exit 0
fi
standalone_target
case $1 in
    install) (( $# == 2 )) || die 2 'Select one firewall manager.'; case $2 in nftables|firewalld|ufw) ;; *) die 2 'Unknown firewall manager.' ;; esac ;;
    nft-status|nft-apply|firewalld-status|firewalld-port|ufw-status|ufw-port) ;;
    *) die 2 'Unknown firewall action. Use --help.' ;;
esac
set -- "${args[@]}" "$@"

# ---- scripts/security/manage.sh ----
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
