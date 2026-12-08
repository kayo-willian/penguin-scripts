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
if [[ ${1:---help} != --help && ${1:-} != -h && ! ( ${1:-} == --dry-run && ( ${2:---help} == --help || ${2:-} == -h ) ) ]]; then standalone_target; fi

# ---- scripts/administration/manage.sh ----
trap 'report_error "$?" "$LINENO"' ERR

help() {
    cat <<'HELP'
Usage: manage.sh [--dry-run] ACTION [ARGS]

  users | groups
  user-add USER | group-add GROUP | group-member USER GROUP
  permissions PATH | chmod OCTAL PATH
  package-info PACKAGE | package-install PACKAGE...
  service-status UNIT.service | service-start UNIT.service | service-stop UNIT.service
  storage
  backup FILE DIRECTORY | restore BACKUP DESTINATION
  timers | schedule NAME CALENDAR /absolute/executable [ARGS...] | unschedule NAME
  clean-cache | vacuum-journal DAYS
HELP
}

restore_file() (
    local original=$1 destination=$2 parent stage saved
    [[ -f $original && ! -L $original ]] || die 2 'Expected a regular backup file.'
    [[ ! -L $destination && ( ! -e $destination || -f $destination ) ]] ||
        die 2 'The restore destination must be a regular file or a new file.'
    if [[ -e $destination ]]; then
        [[ ! $destination -ef $original ]] || die 2 'Choose a different restore destination.'
    fi
    parent=$(dirname -- "$destination")
    [[ -d $parent ]] || die 2 'The destination parent must exist.'
    plan 'Restore the file, backing up an existing destination in its parent directory?' cp -p -- "$original" "$destination"
    if [[ -e $destination ]]; then
        saved=$(backup_file "$destination" "$parent")
        log INFO "Previous file saved at $saved"
    fi
    stage=$(mktemp -d -- "${parent%/}/.penguin-restore.XXXXXXXX")
    trap 'rm -rf -- "$stage"' EXIT
    cp -p -- "$original" "$stage/file"
    mv -T -- "$stage/file" "$destination"
)

if [[ ${1:-} == --dry-run ]]; then dry_run=1; shift; fi
action=${1:---help}
if (( $# )); then shift; fi
case $action in
    --help|-h) help ;;
    users|groups)
        arity 0 "$@"
        if [[ $action == users ]]; then read_command getent passwd; else read_command getent group; fi ;;
    user-add)
        arity 1 "$@"; validate_account "$1"; require_commands getent
        if getent passwd "$1" >/dev/null; then
            printf 'Account already exists: %s\n' "$1"
        else
            mutate 'Create a local account with no password set?' useradd --create-home -- "$1"
        fi ;;
    group-add)
        arity 1 "$@"; validate_account "$1"; require_commands getent
        if getent group "$1" >/dev/null; then
            printf 'Group already exists: %s\n' "$1"
        else
            mutate 'Create a local group?' groupadd -- "$1"
        fi ;;
    group-member)
        arity 2 "$@"; validate_account "$1"; validate_account "$2"
        require_commands getent
        if ! getent passwd "$1" >/dev/null || ! getent group "$2" >/dev/null; then
            die 2 'The user and group must both exist.'
        fi
        mutate 'Add the user to a supplementary group?' usermod --append --groups "$2" -- "$1" ;;
    permissions) arity 1 "$@"; read_command stat --printf='%A %a %U:%G %n\n' -- "$1" ;;
    chmod)
        arity 2 "$@"
        [[ $1 =~ ^0?[0-7]{3}$ && ! -L $2 && -O $2 ]] ||
            die 2 'Expected ordinary octal mode and an owned, non-symlink path.'
        plan 'Change permissions on the selected path?' chmod -- "$1" "$2"
        chmod -- "$1" "$2" ;;
    package-info|package-install)
        (( $# )) || die 2 'Specify at least one package.'
        for name in "$@"; do validate_package "$name"; done
        detect_distro
        if [[ $action == package-install ]]; then
            package_install_plan "$@"
        else
            package_backend
            case $PACKAGE_MANAGER in
                apt-get) read_command apt-cache policy "$@" ;;
                dnf) read_command dnf --cacheonly info "$@" ;;
            esac
        fi ;;
    service-status|service-start|service-stop)
        arity 1 "$@"; validate_service "$1"
        case $action in
            service-status) read_command systemctl --no-pager status -- "$1" ;;
            service-start) mutate 'Start this service now?' systemctl start -- "$1" ;;
            service-stop) mutate 'Stop this service now?' systemctl stop -- "$1" ;;
        esac ;;
    storage) arity 0 "$@"; read_command lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS; read_command df -hP ;;
    backup)
        arity 2 "$@"
        [[ -f $1 && ! -L $1 && -d $2 ]] || die 2 'Expected a regular file and an existing directory.'
        plan 'Create a private copy of the file?' cp -p -- "$1" "$2"
        backup_file "$1" "$2" ;;
    restore) arity 2 "$@"; restore_file "$@" ;;
    timers) arity 0 "$@"; read_command systemctl --user --no-pager list-timers --all ;;
    schedule)
        (( $# >= 3 )) || die 2 'Specify a name, a calendar and an executable.'
        name=$1 calendar=$2
        shift 2
        validate_account "$name"
        [[ $1 == /* && -f $1 && -x $1 ]] || die 2 'Expected an absolute executable path.'
        read_command systemd-analyze calendar -- "$calendar" >/dev/null
        command=(systemd-run --user --expand-environment=no "--unit=penguin-$name" "--on-calendar=$calendar" -- "$@")
        plan 'Create a transient user timer?' "${command[@]}"
        read_command "${command[@]}" ;;
    unschedule)
        arity 1 "$@"; validate_account "$1"
        plan 'Stop this Penguin user timer?' systemctl --user stop -- "penguin-$1.timer"
        read_command systemctl --user stop -- "penguin-$1.timer" ;;
    clean-cache)
        arity 0 "$@"; detect_distro; package_backend
        case $PACKAGE_MANAGER in
            apt-get) mutate 'Clear the APT package cache?' apt-get clean ;;
            dnf) mutate 'Clear downloaded DNF packages?' dnf clean packages ;;
        esac ;;
    vacuum-journal)
        arity 1 "$@"; validate_positive "$1"
        mutate 'Delete archived journal entries outside this retention window?' journalctl "--vacuum-time=${1}d" ;;
    *) die 2 "Unknown administration action: $action" ;;
esac
