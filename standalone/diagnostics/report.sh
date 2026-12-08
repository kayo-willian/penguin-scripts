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
# ---- scripts/diagnostics/report.sh ----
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
Usage: report.sh ACTION [ARGS]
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
