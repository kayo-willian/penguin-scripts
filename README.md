<div align="center">

# Penguin Scripts

**My personal GNU/Linux script toolkit**

Post-installation · Administration · Services · Networking · Security · Monitoring

[![Release](https://img.shields.io/github/v/release/kayo-willian/penguin-scripts?style=flat-square)](https://github.com/kayo-willian/penguin-scripts/releases/latest)
[![Compatibility](https://github.com/kayo-willian/penguin-scripts/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/kayo-willian/penguin-scripts/actions/workflows/ci.yml)
[![Bash](https://img.shields.io/badge/Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)](penguin.sh)
[![License: MIT](https://img.shields.io/badge/License-MIT-2563EB?style=flat-square)](LICENSE)

**English** · [Português (Brasil)](docs/pt-BR/README.md)

</div>

[Getting started](#getting-started-from-scratch) · [Standalone scripts](#standalone-scripts) · [Safety and validation](#safety-and-validation)

## About

Penguin Scripts is a **personal, open-source project**. It collects scripts I prepare for reuse on my own GNU/Linux workstations, servers and lab environments instead of repeating manual configuration. The code is shared under the MIT license for others to inspect, adapt and use.

It is not an enterprise management platform and does not promise universal compatibility. Review the operations before running them, particularly on systems containing important data.

## Target distributions

| Distribution | Architecture | Post-installation script |
| --- | --- | --- |
| Debian 13 (Trixie) | amd64 | [debian.sh](scripts/post-install/debian.sh) |
| Ubuntu 26.04 LTS (Resolute) | amd64 | [ubuntu.sh](scripts/post-install/ubuntu.sh) |
| Fedora 45 (editions with DNF) | x86_64 | [fedora.sh](scripts/post-install/fedora.sh) |

[v1.0.0](https://github.com/kayo-willian/penguin-scripts/releases/tag/v1.0.0) is the first stable release. Desktop and server profiles were tested in clean VMs for all three distributions. See the validation limits below.

## Standalone scripts

**No repository clone needed.** The [`standalone/`](standalone/) directory contains 28 self-contained Bash files with toolkit functions embedded. They do not require `core/`, `penguin.sh`, Git, Node.js, ShellCheck or Bats at runtime. Native system commands, internet access for package installation and sudo where applicable are still required.

For example, download only the Nginx installer, inspect it, grant execution permission and preview before applying:

```bash
curl -fL -o nginx.sh https://raw.githubusercontent.com/kayo-willian/penguin-scripts/main/standalone/services/nginx.sh
less nginx.sh
chmod +x nginx.sh
./nginx.sh --help
./nginx.sh --dry-run
./nginx.sh
```

Alternatively, open a file on GitHub, select **Raw** and save it. If curl is missing, install it with `sudo apt install curl` on Debian/Ubuntu or `sudo dnf install curl` on Fedora.

| Area | Standalone files (select the path) |
| --- | --- |
| Post-installation | [`post-install/debian.sh`](standalone/post-install/debian.sh) · [`post-install/fedora.sh`](standalone/post-install/fedora.sh) · [`post-install/ubuntu.sh`](standalone/post-install/ubuntu.sh) |
| Services | [`services/apache.sh`](standalone/services/apache.sh) · [`services/bind.sh`](standalone/services/bind.sh) · [`services/docker.sh`](standalone/services/docker.sh) · [`services/kea.sh`](standalone/services/kea.sh) · [`services/mariadb.sh`](standalone/services/mariadb.sh) · [`services/nfs.sh`](standalone/services/nfs.sh) · [`services/nginx.sh`](standalone/services/nginx.sh) · [`services/openssh.sh`](standalone/services/openssh.sh) · [`services/podman.sh`](standalone/services/podman.sh) · [`services/postgresql.sh`](standalone/services/postgresql.sh) · [`services/samba.sh`](standalone/services/samba.sh) |
| Networking | [`networking/manage.sh`](standalone/networking/manage.sh) · [`networking/tailscale.sh`](standalone/networking/tailscale.sh) · [`networking/wireguard.sh`](standalone/networking/wireguard.sh) |
| Security | [`security/fail2ban.sh`](standalone/security/fail2ban.sh) · [`security/firewall.sh`](standalone/security/firewall.sh) · [`security/manage.sh`](standalone/security/manage.sh) |
| Monitoring | [`monitoring/grafana.sh`](standalone/monitoring/grafana.sh) · [`monitoring/node-exporter.sh`](standalone/monitoring/node-exporter.sh) · [`monitoring/prometheus.sh`](standalone/monitoring/prometheus.sh) · [`monitoring/zabbix-agent.sh`](standalone/monitoring/zabbix-agent.sh) · [`monitoring/zabbix-server.sh`](standalone/monitoring/zabbix-server.sh) · [`monitoring/zabbix.sh`](standalone/monitoring/zabbix.sh) |
| Administration | [`administration/manage.sh`](standalone/administration/manage.sh) |
| Diagnostics | [`diagnostics/report.sh`](standalone/diagnostics/report.sh) |

Service, VPN, Fail2ban and monitoring scripts default to `install` and require confirmation; post-installation scripts prompt for a profile. Firewall and general-purpose modules show help with no arguments. Use `--help` for options. The `zabbix.sh` file selects agent or server. Site-specific configuration and credentials remain the operator's responsibility.

Examples: `./nginx.sh status`, `./fedora.sh --profile desktop --dry-run`, `./wireguard.sh --dry-run`, `./firewall.sh --dry-run install nftables`, `./zabbix.sh --dry-run server install`.

See the [standalone guide](standalone/README.md) for instructions and limits. These new files derive from the v1.0.0 toolkit but are not included in the original stable tag; that release's VM tests are not exhaustive validation of the standalone edition.

## Getting started from scratch

### 1. Install prerequisites

In a terminal, run only the command for your distribution. Internet access and an account with sudo access are required for package installation and administrative changes.

**Debian / Ubuntu**

```bash
sudo apt update
sudo apt install git bash
```

**Fedora**

```bash
sudo dnf install git bash
```

### 2. Clone the repository

```bash
git clone https://github.com/kayo-willian/penguin-scripts.git
cd penguin-scripts
```

To use the exact validated release rather than the current main branch, optionally run:

```bash
git checkout v1.0.0
```

Run all remaining examples from the repository root.

### 3. Inspect the environment and open the menu

```bash
./penguin.sh --version
./penguin.sh --system
./penguin.sh --list
./penguin.sh
```

Executable scripts already have the executable bit set in Git. If needed, use `bash penguin.sh` instead of `./penguin.sh`. Do not run the entire toolkit with sudo: modules request privileges when needed. The menu opens post-installation profile selection; other entries show the corresponding module's help.

### 4. Run the correct installer

Preview the installation first:

```bash
./penguin.sh --run auto --profile desktop --dry-run
```

To apply it, review the plan and remove `--dry-run`. To run a script directly, choose **only** the line for your distribution:

```bash
# Debian 13
bash scripts/post-install/debian.sh --profile desktop

# Ubuntu 26.04 LTS
bash scripts/post-install/ubuntu.sh --profile desktop

# Fedora 45
bash scripts/post-install/fedora.sh --profile desktop
```

Replace `desktop` with `server` for a server, or use `--profile custom` to select categories. The `--run auto` option detects the distribution; named installers verify the running release and architecture. A full system upgrade is optional (`--upgrade`).

## Profiles and integrations

| Profile | Purpose |
| --- | --- |
| `desktop` | Essentials, administration, networking, development, security, graphical apps and multimedia |
| `server` | Essentials, administration and networking; skips APT recommendations and DNF weak dependencies |
| `custom` | Category selection, including virtualization, containers and Flatpak |

```bash
./penguin.sh --run auto --category development --category containers --dry-run
```

Docker, Tailscale, VS Code, Mullvad Browser and RPM Fusion (Fedora only) integrations are optional. Flatpak/Flathub is also optional. See the [full usage guide](docs/en/USAGE.md) for categories, repositories, requirements and examples.

## Script catalog

Each module can be invoked through the CLI or run directly with Bash. Select a path to inspect the source.

| Area | File | Help command |
| --- | --- | --- |
| Post-installation: Debian | [`scripts/post-install/debian.sh`](scripts/post-install/debian.sh) | `./penguin.sh --run debian --help` |
| Post-installation: Ubuntu | [`scripts/post-install/ubuntu.sh`](scripts/post-install/ubuntu.sh) | `./penguin.sh --run ubuntu --help` |
| Post-installation: Fedora | [`scripts/post-install/fedora.sh`](scripts/post-install/fedora.sh) | `./penguin.sh --run fedora --help` |
| Administration | [`scripts/administration/manage.sh`](scripts/administration/manage.sh) | `./penguin.sh --run admin --help` |
| Services | [`scripts/services/manage.sh`](scripts/services/manage.sh) | `./penguin.sh --run services --help` |
| Networking | [`scripts/networking/manage.sh`](scripts/networking/manage.sh) | `./penguin.sh --run network --help` |
| Security | [`scripts/security/manage.sh`](scripts/security/manage.sh) | `./penguin.sh --run security --help` |
| Monitoring | [`scripts/monitoring/manage.sh`](scripts/monitoring/manage.sh) | `./penguin.sh --run monitoring --help` |
| Diagnostics | [`scripts/diagnostics/report.sh`](scripts/diagnostics/report.sh) | `./penguin.sh --run diagnostics --help` |

Read-only or preview examples:

```bash
./penguin.sh --run admin storage
./penguin.sh --run services plan nginx
./penguin.sh --run network profiles
./penguin.sh --run security --dry-run ssh-harden
./penguin.sh --run monitoring plan prometheus
./penguin.sh --run diagnostics report
```

Example of direct module execution:

```bash
bash scripts/services/manage.sh plan nginx
```

In administration, service, network, security and monitoring modules, place `--dry-run` before a mutating action where supported. The detailed guide describes each module's operations and limits.

The files `scripts/post-install/post-install.sh`, `scripts/post-install/repositories.sh` and the files under `core/` are shared libraries, not standalone commands. Legacy launchers `docs/ubuntu.sh` and `docs/fedora.sh` remain available.

## Repository layout

```text
penguin-scripts/
├── penguin.sh             # CLI / menu
├── core/                  # Shared libraries / bibliotecas
├── scripts/
│   ├── post-install/      # Debian, Ubuntu, Fedora
│   ├── administration/
│   ├── services/
│   ├── networking/
│   ├── security/
│   ├── monitoring/
│   └── diagnostics/
├── standalone/            # Self-contained scripts / scripts independentes
├── tools/                 # Standalone generator
├── docs/
│   ├── en/                # Detailed English guide
│   ├── pt-BR/             # Documentação em português
│   ├── ubuntu.sh          # Legacy launcher / atalho legado
│   └── fedora.sh          # Legacy launcher / atalho legado
├── tests/                 # Local checks and VM tests
├── .github/               # Workflows and Dependabot
├── README.md
├── ROADMAP.md
├── CHANGELOG.md
├── CONTRIBUTING.md
└── LICENSE
```

## Safety and validation

> [!IMPORTANT]
> Review operations and maintain your own backups. The toolkit can install packages, modify configuration and affect services or connectivity. A preview is not a substitute for a VM test. There is no full system backup or automatic transaction rollback. Privileged configuration backups are stored under `/var/backups/penguin-scripts`.

| v1.0.0 evidence | Result |
| --- | --- |
| [Compatibility — release commit](https://github.com/kayo-willian/penguin-scripts/actions/runs/48091690905) | Debian, Ubuntu and Fedora; Bash syntax, ShellCheck and 13 Bats tests |
| [Clean post-installation VMs](https://github.com/kayo-willian/penguin-scripts/actions/runs/48083871364) | Six VMs, desktop and server profiles |
| [Service VM tests](https://github.com/kayo-willian/penguin-scripts/actions/runs/48087714279) | OpenSSH, Nginx, SSH hardening, backup and recovery |

The VM matrices ran during stabilization on commits preceding the final tag; compatibility CI ran on the published commit. Physical hardware, real optional third-party repository transactions and every other privileged workflow were not exhaustively validated. Support is limited to the listed targets and architectures.

## Documentation and maintenance

| Document | Contents |
| --- | --- |
| [Usage guide](docs/en/USAGE.md) | Profiles, repositories, commands and technical limits |
| [Roadmap](ROADMAP.md) | Completed v1.0 scope |
| [Changelog](CHANGELOG.md) | Release history |
| [Contribution and maintenance](CONTRIBUTING.md) | Tests, automation and human review |
| [GitHub Actions](https://github.com/kayo-willian/penguin-scripts/actions) | Results and ongoing maintenance |
| [MIT license](LICENSE) | Terms of use |

Dependabot proposes GitHub Actions updates; applicable workflow failures can open or update issues. AI-proposed changes require human review. AI assistance was used in implementation, documentation and validation.
