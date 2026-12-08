# Penguin Scripts

[Português (Brasil)](docs/pt-BR/README.md)

Penguin Scripts is a Bash toolkit for GNU/Linux automation and administration. v0.2 focuses on post-installation using selectable profiles and package categories.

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

## System changes and validation

The installer presents a plan and asks for `y` or `Y` before using sudo. Review the package manager's transaction prompt. `--upgrade` includes a system upgrade and requires a second confirmation, as does enabling RPM Fusion. Package defaults may start services or require Secure Boot enrollment. Penguin Scripts does not start services explicitly, create a system backup or roll back a partial transaction.

Bash syntax, ShellCheck 0.11.0 and both [test suites](tests/) passed. Tests use release fixtures and simulate sudo, APT, DNF and Flatpak. The [Debian](https://deb.debian.org/debian/dists/trixie/), [Ubuntu](https://archive.ubuntu.com/ubuntu/dists/resolute/) and [Fedora](https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/os/) indexes list the base catalog packages. APT dependency resolution succeeded without sudo for the desktop and server profiles and a custom selection of virtualization, containers and Flatpak on Debian and Ubuntu, using disposable local indexes and an empty package status file. Neither simulated server plan selected a graphical stack. Vendor indexes list the optional APT and RPM packages, and Flathub exposes metadata for the five configured apps. No privileged installation was run. Clean installs, third-party transactions, hardware and end-to-end compatibility are still unverified.

## Project layout

- [penguin.sh](penguin.sh) provides the menu and CLI.
- [core/](core/) contains detection, validation, package operations, logging and file backups.
- [scripts/post-install/](scripts/post-install/) contains the package catalogs and shared installer.
- [docs/](docs/) contains legacy launchers and the Brazilian Portuguese guide.

See the [roadmap](ROADMAP.md), [changelog](CHANGELOG.md) and [MIT license](LICENSE). AI assistance was used in implementation, documentation and validation.
