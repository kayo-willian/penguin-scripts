#!/usr/bin/env bash
set -Eeuo pipefail

dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/../../core/module.sh
source "$dir/../../core/module.sh"
trap 'report_error "$?" "$LINENO"' ERR

help() {
    cat <<'HELP'
Usage: penguin.sh --run admin [--dry-run] ACTION [ARGS]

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
