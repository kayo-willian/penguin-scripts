# Penguin Scripts roadmap

[Português (Brasil)](docs/pt-BR/ROADMAP.md)

## v0.1 — Foundation

- [x] Project identity
- [x] Modular structure
- [x] Bilingual documentation
- [x] Main entry point
- [x] Interactive menu
- [x] Distribution detection
- [x] Shared functions
- [x] Error handling
- [x] Logging
- [x] Backup and confirmation

## v0.2 — Post-installation

- [x] Debian
- [x] Ubuntu
- [x] Fedora
- [x] Package categories
- [x] Desktop and server profiles
- [x] Additional repositories
- [x] Package selection
- [x] End-to-end compatibility validation on clean Debian, Ubuntu and Fedora systems

Catalog packages and optional integrations were checked against upstream indexes. Installer flows were tested with simulated commands.

## v0.3 — System Administration

The feature checklists cover implemented commands. Plans, validation and local file operations can be tested without running privileged changes. See the stability gate for live integration validation.

- [x] Users and groups
- [x] Permissions
- [x] Packages
- [x] systemd services
- [x] Storage
- [x] Backup and restore
- [x] Task scheduling
- [x] System cleanup

## v0.4 — Services

- [x] OpenSSH
- [x] Nginx
- [x] Apache HTTP Server
- [x] Samba
- [x] NFS
- [x] BIND9
- [x] Kea DHCP
- [x] MariaDB
- [x] PostgreSQL
- [x] Docker
- [x] Podman

## v0.5 — Networking

- [x] Network interfaces
- [x] Static IP
- [x] DNS
- [x] Routes
- [x] VLANs
- [x] Connectivity diagnostics
- [x] WireGuard
- [x] Tailscale

## v0.6 — Security

- [x] nftables
- [x] firewalld
- [x] UFW
- [x] SSH hardening
- [x] Fail2ban
- [x] Permission auditing
- [x] Security updates
- [x] Port and service auditing

## v0.7 — Monitoring and Diagnostics

- [x] System and hardware information
- [x] CPU and memory
- [x] Disks
- [x] Log analysis
- [x] Prometheus
- [x] Node Exporter
- [x] Grafana
- [x] Zabbix
- [x] Diagnostic reports

## v1.0 — Maintenance and Stabilization

- [x] GitHub Actions
- [x] Dependabot
- [x] ShellCheck
- [x] Bats
- [x] Automated tests on Debian, Ubuntu and Fedora
- [x] Service smoke tests in virtual machines
- [x] Automatic issue creation on failures
- [x] Evaluate Copilot and AI agents for maintenance
- [x] Review policy for automated changes
- [x] Contribution and maintenance documentation
- [x] Verify representative privileged workflows, including configuration backup and recovery, on supported clean guests
- [x] Publish the first stable release

The [service smoke matrix](https://github.com/kayo-willian/penguin-scripts/actions/runs/48084488009) passed OpenSSH and Nginx checks on Debian, Ubuntu and Fedora. The [clean installation matrix](https://github.com/kayo-willian/penguin-scripts/actions/runs/48083871364) passed the desktop and server profiles on all three distributions. SSH hardening, backup and recovery were tested in disposable guests.
