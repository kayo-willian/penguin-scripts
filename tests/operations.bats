#!/usr/bin/env bats

setup() {
    local root
    root="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
    cp -R "$root/core" "$root/scripts" "$root/penguin.sh" "$BATS_TEST_TMPDIR/"
    cli="$BATS_TEST_TMPDIR/penguin.sh"
    export PENGUIN_TEST_RELEASE="$BATS_TEST_TMPDIR/release"
    export TRACE="$BATS_TEST_TMPDIR/trace"
    # Redirect detection only in the temporary copy.
    # shellcheck disable=SC2016
    sed -i 's@${1:-/etc/os-release}@${1:-$PENGUIN_TEST_RELEASE}@' "$BATS_TEST_TMPDIR/core/distro.sh"
    printf 'ID=debian\nVERSION_ID=13\n' >"$PENGUIN_TEST_RELEASE"
    mkdir "$BATS_TEST_TMPDIR/bin"
    export PATH="$BATS_TEST_TMPDIR/bin:$PATH"
    for tool in sudo apt-get dnf nft firewall-cmd ufw systemctl sshd nmcli wg-quick tailscale; do
        cat >"$BATS_TEST_TMPDIR/bin/$tool" <<'MOCK'
#!/usr/bin/env bash
printf '%s %s\n' "${0##*/}" "$*" >>"$TRACE"
exit 97
MOCK
        chmod +x "$BATS_TEST_TMPDIR/bin/$tool"
    done
}

@test "CLI exposes every module and help without invoking system tools" {
    for module in admin services network security monitoring diagnostics; do
        run "$cli" --run "$module" --help
        [ "$status" -eq 0 ]
        [[ $output == *"Usage:"* ]]
    done
    [ ! -e "$TRACE" ]
}

@test "package installation preview is useful and dry-run has no command effects" {
    run "$cli" --run admin --dry-run package-install nginx
    [ "$status" -eq 0 ]
    [[ $output == *"apt-get install nginx"* ]]
    [ ! -e "$TRACE" ]
}

@test "package, account and service names reject options and metacharacters" {
    run "$cli" --run admin --dry-run package-install --foo
    [ "$status" -eq 2 ]
    run "$cli" --run admin --dry-run user-add 'a;id'
    [ "$status" -eq 2 ]
    run "$cli" --run admin --dry-run service-start ../../test.service
    [ "$status" -eq 2 ]
    [ ! -e "$TRACE" ]
}

@test "backup and restore retain the previous contents" {
    file="$BATS_TEST_TMPDIR/file with spaces"
    mkdir "$BATS_TEST_TMPDIR/backups"
    printf 'before\n' >"$file"
    printf 'y\n' | "$cli" --run admin backup "$file" "$BATS_TEST_TMPDIR/backups" >"$BATS_TEST_TMPDIR/backup-path"
    IFS= read -r backup <"$BATS_TEST_TMPDIR/backup-path"
    printf 'after\n' >"$file"
    printf 'y\n' | "$cli" --run admin restore "$backup" "$file"
    [ "$(cat "$file")" = before ]
    [ "$(cat "$BATS_TEST_TMPDIR"/penguin-backup.*/"file with spaces")" = after ]
}

@test "administration cancellation leaves filesystem and commands untouched" {
    local f="$BATS_TEST_TMPDIR/file"
    printf 'current\n' >"$f"
    printf 'n\n' | "$cli" --run admin backup "$f" "$BATS_TEST_TMPDIR"
    [ -z "$(find "$BATS_TEST_TMPDIR" -maxdepth 1 -name 'penguin-backup.*' -print)" ]
    [ ! -e "$TRACE" ]
}

@test "service install and lifecycle plans map distribution packages" {
    run "$cli" --run services plan apache
    [ "$status" -eq 0 ]
    [[ $output == *"apache2.service"* ]]
    printf 'ID=fedora\nVERSION_ID=45\n' >"$PENGUIN_TEST_RELEASE"
    run "$cli" --run services --dry-run install apache
    [ "$status" -eq 0 ]
    [[ $output == *"dnf install httpd"* ]]
    run "$cli" --run services --dry-run start openssh
    [ "$status" -eq 0 ]
    [[ $output == *"sshd.service"* ]]
    [ ! -e "$TRACE" ]
}

@test "network dry-run stages DNS, CIDR and VLAN without invoking nmcli" {
    uuid=00000000-0000-0000-0000-000000000001
    run "$cli" --run network --dry-run static-ip "$uuid" 192.0.2.10/24 192.0.2.1
    [ "$status" -eq 0 ]
    [[ $output == *"ipv4.method manual"* ]]
    run "$cli" --run network --dry-run dns "$uuid" 6 2001:db8::53
    [ "$status" -eq 0 ]
    [[ $output == *"ipv6.ignore-auto-dns yes"* ]]
    run "$cli" --run network --dry-run vlan eth0 vlan20 20
    [ "$status" -eq 0 ]
    [[ $output == *"connection.autoconnect no"* ]]
    run "$cli" --run network --dry-run vlan eth0 vlan9 4095
    [ "$status" -eq 2 ]
    [ ! -e "$TRACE" ]
}

@test "firewall previews and hardening plans make no system changes" {
    run "$cli" --run security --dry-run firewalld-port public 443/tcp add
    [ "$status" -eq 0 ]
    [[ $output == *"--permanent --zone=public --add-port=443/tcp"* ]]
    run "$cli" --run security --dry-run ufw-port allow 99999/tcp
    [ "$status" -eq 2 ]
    run "$cli" --run security --dry-run ssh-harden
    [ "$status" -eq 0 ]
    [[ $output == *"00-00-penguin-hardening.conf"* ]]
    [ ! -e "$TRACE" ]
}

@test "monitoring dry-run avoids vendor and package commands" {
    run "$cli" --run monitoring --dry-run install grafana
    [ "$status" -eq 0 ]
    [[ $output == *"signed Grafana APT source"* ]]
    [ ! -e "$TRACE" ]
}

@test "all named service and monitoring plans resolve on supported distributions" {
    for distro in debian ubuntu fedora; do
        printf 'ID=%s\n' "$distro" >"$PENGUIN_TEST_RELEASE"
        for service in openssh nginx apache samba nfs bind kea mariadb postgresql docker podman; do
            run "$cli" --run services plan "$service"
            [ "$status" -eq 0 ]
            [[ $output == *"Packages: "* && $output == *"Unit: "* ]]
        done
        for service in prometheus node-exporter grafana zabbix-agent zabbix-server; do
            run "$cli" --run monitoring plan "$service"
            [ "$status" -eq 0 ]
            [[ $output == *"Package: "* && $output == *".service"* ]]
        done
    done
    run "$cli" --run monitoring plan zabbix-server
    [[ $output == *"Unit: zabbix-server-pgsql.service"* ]]
    [ ! -e "$TRACE" ]
}

@test "chmod affects only the selected owned file and reports its mode" {
    file="$BATS_TEST_TMPDIR/permission example"
    touch "$file"
    printf 'y\n' | "$cli" --run admin chmod 640 "$file"
    run "$cli" --run admin permissions "$file"
    [ "$status" -eq 0 ]
    [[ $output == *" 640 "* ]]
    ln -s "$file" "$BATS_TEST_TMPDIR/link"
    run "$cli" --run admin --dry-run chmod 600 "$BATS_TEST_TMPDIR/link"
    [ "$status" -eq 2 ]
    [ ! -e "$TRACE" ]
}

@test "networking rejects an impossible IPv4 address" {
    run "$cli" --run network --dry-run static-ip 00000000-0000-0000-0000-000000000001 192.0.2.999/24
    [ "$status" -eq 2 ]
    [ ! -e "$TRACE" ]
}

@test "system report reads capacity and disk data without issuing privileged commands" {
    run "$cli" --run diagnostics report
    [ "$status" -eq 0 ]
    [[ $output == *"## CPU and memory"* && $output == *"## Storage"* ]]
    [ ! -e "$TRACE" ]
}
