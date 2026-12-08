#!/usr/bin/env bash
set -Eeuo pipefail

dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/../../core/module.sh
source "$dir/../../core/module.sh"
trap 'report_error "$?" "$LINENO"' ERR

system_info() {
    detect_distro
    printf '%s %s (%s)\n' "$DISTRO_NAME" "$DISTRO_VERSION" "$ARCHITECTURE"
    read_command uname -sr
    read_command lscpu
}

capacity() {
    read_command uptime
    read_command free -h
}

disks() {
    read_command lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
    read_command df -hP
}

logs() {
    local lines=$1 unit=${2:-}
    local -a command=(journalctl --quiet --no-pager --since '24 hours ago' -n "$lines" -p warning)
    validate_positive "$lines"
    (( lines <= 1000 )) || die 2 'Choose at most 1000 log lines.'
    if [[ -n $unit ]]; then
        validate_service "$unit"
        command+=(-u "$unit")
    fi
    read_command "${command[@]}"
}

section() {
    local title=$1
    shift
    printf '\n## %s\n' "$title"
    "$@"
}

action=${1:---help}
if (( $# )); then shift; fi
case $action in
    --help|-h)
        cat <<'HELP'
Usage: penguin.sh --run diagnostics ACTION [ARGS]
  system | capacity | disks | logs [LINES [UNIT.service]] | report
  Report prints system, CPU, memory and disk data to standard output.
  Logs show recent warnings and errors the current user can read.
HELP
        ;;
    system) arity 0 "$@"; system_info ;;
    capacity) arity 0 "$@"; capacity ;;
    disks) arity 0 "$@"; disks ;;
    logs) (( $# <= 2 )) || die 2 'Expected up to two logging arguments.'; logs "${1:-50}" "${2:-}" ;;
    report)
        arity 0 "$@"
        printf '# Penguin Scripts diagnostics\n'
        read_command date -u '+%Y-%m-%dT%H:%M:%SZ'
        section 'System' system_info
        section 'CPU and memory' capacity
        section 'Storage' disks ;;
    *) die 2 "Unknown diagnostics action: $action" ;;
esac
