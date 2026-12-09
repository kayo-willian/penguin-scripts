# Penguin Scripts — Usage guide

[Home](../../README.md) · [Português (Brasil)](../pt-BR/USAGE.md)

See the README to install Git, clone the repository and select your distribution. This guide collects the technical details of the personal toolkit.

## Command reference

Run these examples from the repository root. Consult the module's own help for accepted arguments. The examples are read-only or previews, not a mandatory sequence.

| Area | Path | Example |
| --- | --- | --- |
| Post-installation: Debian | [scripts/post-install/debian.sh](../../scripts/post-install/debian.sh) | `./penguin.sh --run debian --profile server --dry-run` |
| Post-installation: Ubuntu | [scripts/post-install/ubuntu.sh](../../scripts/post-install/ubuntu.sh) | `./penguin.sh --run ubuntu --profile desktop --dry-run` |
| Post-installation: Fedora | [scripts/post-install/fedora.sh](../../scripts/post-install/fedora.sh) | `./penguin.sh --run fedora --profile desktop --dry-run` |
| Administration | [scripts/administration/manage.sh](../../scripts/administration/manage.sh) | `./penguin.sh --run admin storage` |
| Services | [scripts/services/manage.sh](../../scripts/services/manage.sh) | `./penguin.sh --run services plan nginx` |
| Networking | [scripts/networking/manage.sh](../../scripts/networking/manage.sh) | `./penguin.sh --run network profiles` |
| Security | [scripts/security/manage.sh](../../scripts/security/manage.sh) | `./penguin.sh --run security --dry-run ssh-harden` |
| Monitoring | [scripts/monitoring/manage.sh](../../scripts/monitoring/manage.sh) | `./penguin.sh --run monitoring plan prometheus` |
| Diagnostics | [scripts/diagnostics/report.sh](../../scripts/diagnostics/report.sh) | `./penguin.sh --run diagnostics report` |

### Available operations

- **Administration:** `users`, `groups`, `user-add`, `group-add`, `group-member`, `permissions`, `chmod`, `package-info`, `package-install`, `service-status`, `service-start`, `service-stop`, `storage`, `backup`, `restore`, `timers`, `schedule`, `unschedule`, `clean-cache`, `vacuum-journal`.
- **Services:** `plan`, `install`, `status`, `check`, `start`, `stop`; use a service identifier such as `nginx` or `openssh`.
- **Networking:** `interfaces`, `profiles`, `routes`, `dns-status`, `static-ip`, `dhcp`, `dns`, `route-add`, `vlan`, `diagnose`; WireGuard and Tailscale actions.
- **Security:** `install`, `nft-status`, `nft-apply`, `firewalld-status`, `firewalld-port`, `ufw-status`, `ufw-port`, `ssh-audit`, `ssh-harden`, `fail2ban-status`, `fail2ban-ssh`, `audit-permissions`, `audit-ports`, `audit-services`, `security-updates`.
- **Monitoring:** `plan`, `install`, `status`, `start`, `stop`, `health`; components `prometheus`, `node-exporter`, `grafana`, `zabbix-agent`, `zabbix-server`.
- **Diagnostics:** `system`, `capacity`, `disks`, `logs`, `report`.

## Profiles and categories

| Profile | Categories |
| --- | --- |
| `desktop` | `essential`, `administration`, `networking`, `development`, `security`, `desktop`, `multimedia` |
| `server` | `essential`, `administration`, `networking`. APT recommendations and DNF weak dependencies are omitted. |
| `custom` | Choose from `essential`, `administration`, `networking`, `development`, `security`, `desktop`, `multimedia`, `virtualization`, `containers` and `flatpak`. |

Repeat `--category NAME` to select multiple categories. Categories supplied on the command line imply `custom`. With no profile or categories, the installer asks for a profile. Enter a blank line or close input to cancel. `--dry-run` shows the plan without running sudo, refreshing package metadata, configuring repositories or installing anything.

## Optional repositories

- Repeat `--repo docker`, `--repo tailscale`, `--repo vscode` or `--repo mullvad` to enable that vendor's repository and install its packages. Graphical integrations are unavailable in the server profile.
- On Fedora, `--repo rpmfusion` adds codecs for `multimedia` and VirtualBox packages for `virtualization`, depending on the selected categories. Fedora's default plan uses FFmpeg Free. RPM Fusion does not force FFmpeg replacement.
- The `flatpak` category installs Flatpak and opts into the signed Flathub remote for the current user. If adding that remote changes an existing Flatpak configuration, the installer first copies it to `${XDG_STATE_HOME:-$HOME/.local/state}/penguin-scripts/backups`.

APT integrations use a separate signing key for each source. DNF checks package signatures and uses Fedora's `distribution-gpg-keys` package for RPM Fusion. Existing APT and DNF source files are left in place. Review existing or manually disabled sources if a package has no candidate. External APT integrations require `curl` to be present before starting.

## Post-installation safety and validation

The installer presents a plan and asks for `y` or `Y` before using sudo. Review the package manager's transaction prompt. `--upgrade` includes a system upgrade and requires a second confirmation, as does enabling RPM Fusion. Package defaults may start services or require Secure Boot enrollment. Penguin Scripts does not start services explicitly, create a system backup or roll back a partial transaction.

Bash syntax, ShellCheck 0.11.0 and both [test suites](../../tests/) passed. Tests use release fixtures and simulate sudo, APT, DNF and Flatpak. The [Debian](https://deb.debian.org/debian/dists/trixie/), [Ubuntu](https://archive.ubuntu.com/ubuntu/dists/resolute/) and [Fedora](https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/os/) indexes list the base catalog packages. APT dependency resolution succeeded without sudo for the desktop and server profiles and a custom selection of virtualization, containers and Flatpak on Debian and Ubuntu, using disposable local indexes and an empty package status file. Neither simulated server plan selected a graphical stack. Vendor indexes list the optional APT and RPM packages, and Flathub exposes metadata for the five configured apps. The desktop and server profiles passed on clean Debian, Ubuntu and Fedora guests. Privileged installation tests ran in disposable guests. Live transactions with optional third-party repositories and physical hardware remain outside this test matrix.

## Administration, services and monitoring

The stable release adds modules for the remaining areas. Use `--list` and each module's `--help` to see all commands. For mutating commands in these modules, put `--dry-run` immediately before the action.

```bash
./penguin.sh --run admin storage
./penguin.sh --run admin --dry-run group-add operators
./penguin.sh --run admin backup ./config.conf ./existing-backups
./penguin.sh --run services plan nginx
./penguin.sh --run services --dry-run install apache
./penguin.sh --run network profiles
./penguin.sh --run network --dry-run vlan eth0 vlan20 20
./penguin.sh --run security --dry-run ssh-harden
./penguin.sh --run monitoring plan prometheus
./penguin.sh --run diagnostics report
```

| Module | Workflow and limits |
| --- | --- |
| Administration | Read or manage local accounts, groups, modes, packages, systemd services and disk usage. Backup and restore handle individual files. Scheduling creates a transient user timer, which can be lost at logout or reboot. Cleanup covers package caches and archived journal retention. |
| Services | Install, inspect, validate, start and stop OpenSSH, Nginx, Apache, Samba, NFS, BIND, Kea, MariaDB, PostgreSQL, Docker and the Podman user socket. The toolkit uses distribution configuration. Populate site-specific DNS, DHCP, share and database settings first. Fedora PostgreSQL can require cluster initialization. |
| Networking | Configure persistent NetworkManager profiles for IPv4, DNS, routes and VLANs. Existing profile files are backed up. Changes remain staged until activation, which can interrupt connectivity. WireGuard uses a trusted system `wg-quick` profile. Tailscale enrollment is interactive and leaves DNS and subnet routes disabled on connect. |
| Security | Audit permission bits, local listening ports and systemd services. Back up firewall state and review which manager controls it before editing. SSH and Fail2ban drop-ins are validated before any operator reload. APT security updates use the host's unattended-upgrades policy. DNF selects security advisories. |
| Monitoring and diagnostics | Install and inspect Prometheus, Node Exporter, Grafana and Zabbix. APT Grafana installation enables the signed vendor source after confirmation. Configure authentication, scrape targets, access controls and Zabbix database initialization before exposing services. Reports go to stdout. Review operational details before sharing them. |

System configuration backups are in the root-only directory `/var/backups/penguin-scripts`. Restore privileged configuration through the owning tool after reviewing the backup. Start commands affect the current runtime state. Distribution packages may enable or start services when installed.

See [CONTRIBUTING.md](../../CONTRIBUTING.md) for compatibility checks, service VM tests, automated issue reporting and release criteria.

v1.0.0 passed local ShellCheck, syntax checks, the smoke and post-installation suites, and 13 Bats tests. Live changes to firewalls, SSH, NetworkManager or production services were excluded from local testing. The [roadmap](../../ROADMAP.md) records the completed scope and stable release evidence.


## Troubleshooting a failed operation

- Confirm the detected distribution, version and architecture with `./penguin.sh --system`; do not substitute another distribution's package manager.
- Repeat a supported mutating command with `--dry-run` in the documented position to inspect the plan. Do not rerun an interrupted package transaction blindly; first inspect the package manager's own error and recovery guidance.
- For a failed service, inspect `systemctl status SERVICE` and `journalctl -u SERVICE -b` using the actual systemd unit name.
- For remote network or firewall changes, keep console access available before applying changes. A preview does not guarantee that connectivity will survive activation.
- Redact hostnames, addresses, credentials and other sensitive details before sharing logs.

## Standalone scripts

To run a single file, see the [standalone guide](../../standalone/README.md). No toolkit clone is required.
