#!/usr/bin/env bash
set -Eeuo pipefail

dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=SCRIPTDIR/../../core/module.sh
source "$dir/../../core/module.sh"
trap 'report_error "$?" "$LINENO"' ERR

grafana_apt_install() (
    local repo_tmp
    plan 'Add the signed Grafana APT source and install Grafana?' apt-get install grafana
    require_commands curl grep mktemp sed
    select_package_manager
    # shellcheck source=SCRIPTDIR/../post-install/repositories.sh
    source "$dir/../post-install/repositories.sh"
    repo_tmp=$(mktemp -d)
    trap 'rm -rf -- "$repo_tmp"' EXIT
    add_apt_repo grafana https://apt.grafana.com stable main https://apt.grafana.com/gpg.key
    update_package_index
    install_packages grafana
)

if [[ ${1:-} == --dry-run ]]; then dry_run=1; shift; fi
if [[ ${1:---help} == --help || ${1:-} == -h ]]; then
    cat <<'HELP'
Usage: penguin.sh --run monitoring [--dry-run] ACTION COMPONENT
  Actions: plan, install, status, start, stop, health
  Components: prometheus, node-exporter, grafana, zabbix-agent, zabbix-server
  Health checks use the local default endpoint or configuration check.
HELP
    exit 0
fi

arity 2 "$@"
action=$1 component=$2
detect_distro
package_backend
case $component in
    prometheus)
        package=prometheus unit=prometheus
        health=(curl --noproxy '*' --fail --silent --show-error --max-time 5 http://127.0.0.1:9090/-/ready) ;;
    node-exporter)
        package=prometheus-node-exporter unit=prometheus-node-exporter
        if [[ $DISTRO_ID == fedora ]]; then package=node-exporter unit=node_exporter; fi
        health=(curl --noproxy '*' --fail --silent --show-error --max-time 5 --output /dev/null http://127.0.0.1:9100/metrics) ;;
    grafana)
        package=grafana unit=grafana-server
        health=(curl --noproxy '*' --fail --silent --show-error --max-time 5 http://127.0.0.1:3000/api/health) ;;
    zabbix-agent)
        package=zabbix-agent unit=zabbix-agent
        health=(zabbix_agentd -t agent.ping) ;;
    zabbix-server)
        package=zabbix-server-pgsql unit=zabbix-server
        if [[ $DISTRO_ID == fedora ]]; then unit=zabbix-server-pgsql; fi
        health=(systemctl --no-pager is-active "$unit.service") ;;
    *) die 2 "Unknown monitoring component: $component" ;;
esac

case $action in
    plan)
        printf '%s (%s)\nPackage: %s\nUnit: %s.service\n' "$component" "$DISTRO_ID" "$package" "$unit"
        if [[ $component == grafana && $PACKAGE_MANAGER == apt-get ]]; then
            printf 'Optional vendor source: https://apt.grafana.com\n'
        fi ;;
    install)
        if [[ $component == grafana && $PACKAGE_MANAGER == apt-get ]]; then
            grafana_apt_install
        else
            package_install_plan "$package"
        fi ;;
    status) read_command systemctl --no-pager status -- "$unit.service" ;;
    start|stop) mutate "Run $action for $unit.service?" systemctl "$action" -- "$unit.service" ;;
    health)
        if (( dry_run )); then show_command "${health[@]}"; else read_command "${health[@]}"; fi ;;
    *) die 2 "Unknown monitoring action: $action" ;;
esac
