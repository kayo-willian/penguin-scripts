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
  -r, --run        Run a module (use --list and add --help for options)
HELP
}

list_modules() {
    printf '%s\n' 'Post-installation' \
        '  debian  Debian 13 (amd64)' \
        '  ubuntu  Ubuntu 26.04 LTS (amd64)' \
        '  fedora  Fedora 45 (x86_64)' \
        '  auto  Select the detected distribution' \
        'Operations' '  admin  System administration' '  services  Service management' \
        '  network  Network profiles and tunnels' '  security  Hardening and auditing' \
        '  monitoring  Monitoring components' '  diagnostics  System information and reports'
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
        admin) exec bash "$project_dir/scripts/administration/manage.sh" "$@" ;;
        services) exec bash "$project_dir/scripts/services/manage.sh" "$@" ;;
        network) exec bash "$project_dir/scripts/networking/manage.sh" "$@" ;;
        security) exec bash "$project_dir/scripts/security/manage.sh" "$@" ;;
        monitoring) exec bash "$project_dir/scripts/monitoring/manage.sh" "$@" ;;
        diagnostics) exec bash "$project_dir/scripts/diagnostics/report.sh" "$@" ;;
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
    printf 'Penguin Scripts v1.0.0-rc.1\n\n'
    show_system
    printf '\n%s\n' '1) Post-installation profile' '2) Administration' '3) Services' \
        '4) Networking' '5) Security' '6) Monitoring' '7) Diagnostics' '0) Exit'
    while true; do
        printf 'Choose an option: ' >&2
        IFS= read -r choice || return 0
        case $choice in
            1) run_module auto ;;
            2) run_module admin --help ;;
            3) run_module services --help ;;
            4) run_module network --help ;;
            5) run_module security --help ;;
            6) run_module monitoring --help ;;
            7) run_module diagnostics --help ;;
            0) return 0 ;;
            *) log WARN 'Invalid option. Choose 0 through 7.' ;;
        esac
    done
}

case ${1:-} in
    '') (( $# == 0 )) || die 2 'Empty option. Use --help.'; menu ;;
    -h|--help|-V|--version|-l|--list|--system)
        (( $# == 1 )) || die 2 'Unexpected arguments. Use --help.'
        case $1 in
            -h|--help) usage ;;
            -V|--version) printf 'Penguin Scripts v1.0.0-rc.1\n' ;;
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
