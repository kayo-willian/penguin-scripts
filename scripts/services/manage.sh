#!/usr/bin/env bash
set -Eeuo pipefail

dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/../../core/module.sh
source "$dir/../../core/module.sh"
trap 'report_error "$?" "$LINENO"' ERR

if [[ ${1:-} == --dry-run ]]; then dry_run=1; shift; fi
if [[ ${1:---help} == --help || ${1:-} == -h ]]; then
    cat <<'HELP'
Usage: penguin.sh --run services [--dry-run] ACTION SERVICE [CONFIG]
  Actions: plan, install, status, check, start, stop
  Services: openssh, nginx, apache, samba, nfs, bind, kea, mariadb,
            postgresql, docker, podman
  CONFIG is an optional path for 'check' with BIND or Kea.
  Prepare site-specific configuration with the distribution's tools before start.
HELP
    exit 0
fi

(( $# >= 2 && $# <= 3 )) || die 2 'Specify an action and service. Use --help.'
action=$1 service=$2 config=${3:-}
if (( $# == 3 )); then
    [[ $action == check && ( $service == bind || $service == kea ) &&
        $config == /* && -f $config ]] || die 2 'Expected an absolute, existing BIND or Kea configuration path.'
fi
detect_distro
package_backend
case $service in
    openssh) packages=(openssh-server); unit=ssh ;;
    nginx) packages=(nginx); unit=nginx ;;
    apache) packages=(apache2); unit=apache2 ;;
    samba) packages=(samba); unit=smbd ;;
    nfs) packages=(nfs-kernel-server); unit=nfs-server ;;
    bind) packages=(bind9); unit=named ;;
    kea) packages=(kea-dhcp4-server); unit=kea-dhcp4-server ;;
    mariadb) packages=(mariadb-server); unit=mariadb ;;
    postgresql) packages=(postgresql); unit=postgresql ;;
    docker) packages=(docker.io); unit=docker ;;
    podman) packages=(podman); unit=podman.socket ;;
    *) die 2 "Unknown service: $service" ;;
esac

if [[ $DISTRO_ID == fedora ]]; then
    case $service in
        openssh) unit=sshd ;;
        apache) packages=(httpd); unit=httpd ;;
        samba) unit=smb ;;
        nfs) packages=(nfs-utils) ;;
        bind) packages=(bind) ;;
        kea) packages=(kea); unit=kea-dhcp4 ;;
        postgresql) packages=(postgresql-server) ;;
        docker) packages=(moby-engine docker-cli) ;;
    esac
fi
if [[ $unit != *.socket ]]; then unit+=.service; fi

check_service() {
    local -a command
    case $service in
        openssh) command=(sshd -t) ;;
        nginx) command=(nginx -t) ;;
        apache)
            if [[ $DISTRO_ID == fedora ]]; then command=(httpd -t); else command=(apache2ctl configtest); fi ;;
        samba) command=(testparm -s) ;;
        nfs) command=(exportfs -s) ;;
        bind)
            command=(named-checkconf)
            if [[ -n $config ]]; then command+=("$config"); fi ;;
        kea) command=(kea-dhcp4 -t "${config:-/etc/kea/kea-dhcp4.conf}") ;;
        mariadb) command=(mariadb-admin ping) ;;
        postgresql) command=(pg_isready) ;;
        docker) command=(docker info --format '{{.ServerVersion}}') ;;
        podman) command=(podman info --format '{{.Host.OCIRuntime.Name}}') ;;
    esac
    if (( dry_run )); then show_command "${command[@]}"; return; fi
    case $service in
        openssh|nginx|apache|nfs|bind|kea) admin "${command[@]}" ;;
        *) read_command "${command[@]}" ;;
    esac
}

case $action in
    plan) printf '%s (%s)\nPackages: %s\nUnit: %s\n' "$service" "$DISTRO_ID" "${packages[*]}" "$unit" ;;
    install) package_install_plan "${packages[@]}" ;;
    check) check_service ;;
    status|start|stop)
        if [[ $service == podman ]]; then
            command=(systemctl --user --no-pager "$action" -- "$unit")
            if [[ $action != status ]]; then plan "Run Podman user socket $action?" "${command[@]}"; fi
            read_command "${command[@]}"
        elif [[ $action == status ]]; then
            read_command systemctl --no-pager status -- "$unit"
        else
            mutate "Run $action for $unit?" systemctl "$action" -- "$unit"
        fi ;;
    *) die 2 "Unknown service action: $action" ;;
esac
