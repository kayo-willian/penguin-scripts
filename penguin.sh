#!/usr/bin/env bash
set -Eeuo pipefail

project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=core/common.sh
source "$project_dir/core/common.sh"
trap 'report_error "$?" "$LINENO"' ERR

usage() {
    cat <<'HELP'
Usage: penguin.sh [--help | --version | --list | --system | --run MODULE [OPTIONS]]

With no arguments, open the interactive menu.
  -h, --help       Show this help
  -V, --version    Show the toolkit version
  -l, --list       List available modules
      --system     Show detected distribution, version, variant and architecture
  -r, --run        Run auto, debian, ubuntu or fedora (add --help for options)
HELP
}

list_modules() {
    printf '%s\n' 'Post-installation' \
        '  debian  Debian 13 (amd64)' \
        '  ubuntu  Ubuntu 26.04 LTS (amd64)' \
        '  fedora  Fedora 45 (x86_64)'
}

run_module() {
    local module=$1
    shift
    if [[ $module == auto ]]; then
        require_commands uname
        detect_distro
        module=$DISTRO_ID
        case $module in
            debian|ubuntu|fedora) ;;
            *) die 3 "No installer for detected distribution: $module" ;;
        esac
    fi
    case $module in
        debian|ubuntu|fedora) exec bash "$project_dir/scripts/post-install/$module.sh" "$@" ;;
        *) die 2 "Unknown module: $module. Use --list." ;;
    esac
}

show_system() {
    require_commands uname
    detect_distro
    printf 'Distribution: %s (%s)\nVersion: %s\nVariant: %s\nArchitecture: %s\n' \
        "$DISTRO_NAME" "$DISTRO_ID" "$DISTRO_VERSION" "$DISTRO_VARIANT" "$ARCHITECTURE"
}

menu() {
    local choice
    printf 'Penguin Scripts v0.2.0\n\n'
    show_system
    printf '\n%s\n' 'Post-installation (available on the listed targets)' \
        '  1) Select a profile for the detected distribution' \
        'Planned: Administration, Services, Networking, Security, Monitoring and Diagnostics' '  0) Exit'
    while true; do
        printf 'Choose an option: ' >&2
        IFS= read -r choice || return 0
        case $choice in
            1) run_module auto ;;
            0) return 0 ;;
            *) log WARN 'Invalid option. Choose 0 or 1.' ;;
        esac
    done
}

case ${1:-} in
    '') (( $# == 0 )) || die 2 'Empty option. Use --help.'; menu ;;
    -h|--help|-V|--version|-l|--list|--system)
        (( $# == 1 )) || die 2 'Unexpected arguments. Use --help.'
        case $1 in
            -h|--help) usage ;;
            -V|--version) printf 'Penguin Scripts v0.2.0\n' ;;
            -l|--list) list_modules ;;
            --system) show_system ;;
        esac
        ;;
    -r|--run)
        (( $# >= 2 )) || die 2 'Specify one module. Use --list.'
        shift
        run_module "$@"
        ;;
    *) die 2 "Unknown option: $1. Use --help." ;;
esac
