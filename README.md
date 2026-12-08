# Penguin Scripts

[Português (Brasil)](docs/pt-BR/README.md)

Penguin Scripts is a Bash toolkit for GNU/Linux automation and administration. v1.0.0 includes post-installation profiles and modules for administration, services, networking, security and diagnostics.

| Target | Architecture checked against the package indexes |
| --- | --- |
| Debian 13 (Trixie) | amd64 |
| Ubuntu 26.04 LTS (Resolute) | amd64 |
| Fedora 45 | x86_64 on editions with DNF |

## Get started

Install Git and Bash through your distribution's package manager if needed. Clone and run as a regular user. System installation also requires sudo, APT or DNF, and access to the selected repositories. Ubuntu categories can require Universe or Multiverse to be enabled.

```bash
git clone https://github.com/kayo-willian/penguin-scripts.git
cd penguin-scripts
./penguin.sh
./penguin.sh --system
./penguin.sh --list
./penguin.sh --run auto --help
./penguin.sh --run auto --profile desktop --dry-run
./penguin.sh --run debian --profile server
./penguin.sh --run ubuntu --category development --category containers --dry-run
./penguin.sh --run fedora --category multimedia --repo rpmfusion --dry-run
```

`auto` chooses a module from the detected distribution. Named modules also check the running release and architecture. You can run `bash scripts/post-install/debian.sh` with the same options. The original `bash docs/ubuntu.sh` and `bash docs/fedora.sh` entry points open profile selection and accept those options too.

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

Bash syntax, ShellCheck 0.11.0 and both [test suites](tests/) passed. Tests use release fixtures and simulate sudo, APT, DNF and Flatpak. The [Debian](https://deb.debian.org/debian/dists/trixie/), [Ubuntu](https://archive.ubuntu.com/ubuntu/dists/resolute/) and [Fedora](https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/os/) indexes list the base catalog packages. APT dependency resolution succeeded without sudo for the desktop and server profiles and a custom selection of virtualization, containers and Flatpak on Debian and Ubuntu, using disposable local indexes and an empty package status file. Neither simulated server plan selected a graphical stack. Vendor indexes list the optional APT and RPM packages, and Flathub exposes metadata for the five configured apps. The desktop and server profiles passed on clean Debian, Ubuntu and Fedora guests. Privileged installation tests ran in disposable guests. Live transactions with optional third-party repositories and physical hardware remain outside this test matrix.

## Project layout

- [penguin.sh](penguin.sh) provides the menu and CLI.
- [core/](core/) contains detection, validation, package operations, logging and file backups.
- [scripts/post-install/](scripts/post-install/) contains the package catalogs and shared installer.
- [docs/](docs/) contains legacy launchers and the Brazilian Portuguese guide.

See the [roadmap](ROADMAP.md), [changelog](CHANGELOG.md) and [MIT license](LICENSE). AI assistance was used in implementation, documentation and validation.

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

See [CONTRIBUTING.md](CONTRIBUTING.md) for compatibility checks, service VM tests, automated issue reporting and release criteria.

v1.0.0 passed local ShellCheck, syntax checks, the smoke and post-installation suites, and 13 Bats tests. Live changes to firewalls, SSH, NetworkManager or production services were excluded from local testing. The [roadmap](ROADMAP.md) tracks remaining integration and stability checks.
