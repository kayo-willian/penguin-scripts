# Penguin Scripts

[Português (Brasil)](docs/pt-BR/README.md)

Penguin Scripts is a Bash toolkit for GNU/Linux automation and system administration. v0.1 establishes the modular command-line interface and shared libraries and carries forward the existing desktop post-installers.

| Distribution | Status in v0.1 |
| --- | --- |
| Ubuntu 26.04 LTS (amd64) | Existing desktop installer available for this target |
| Fedora 45 Workstation | Existing desktop installer available for this target |
| Debian | Distribution detection and APT backend available. Post-installation is planned. |

Administration, services, networking, security, monitoring and diagnostics are on the [roadmap](ROADMAP.md).

## Get started

Install Git and Bash through your distribution's package manager if needed. Clone and run as a regular user.

```bash
git clone https://github.com/kayo-willian/penguin-scripts.git
cd penguin-scripts
./penguin.sh
./penguin.sh --help
./penguin.sh --version
./penguin.sh --list
./penguin.sh --system
```

Choose the installer that matches your desktop. The modules also run independently of the menu.

```bash
./penguin.sh --run ubuntu
./penguin.sh --run fedora
bash scripts/post-install/ubuntu.sh
bash scripts/post-install/fedora.sh
```

The existing commands `bash docs/ubuntu.sh` and `bash docs/fedora.sh` still work.

## System changes and validation

The installers require sudo access and ask for a `y` or `Y` before using it. They upgrade the system, enable third-party repositories and install packages and desktop applications. Review each package-manager transaction. Fedora's codec transaction may remove conflicting packages, and some installed packages can start services. Read the module and back up the system before proceeding. The shared file backup helper is available to module authors. The installers do not take a system backup or roll back completed transactions after a failure.

Logs go to standard error. Exit status 2 indicates invalid arguments, 3 indicates an unmet system requirement, and 4 indicates missing dependencies. Declining confirmation or closing input at the prompt cancels with exit status 0. A failing installer command can return its own status.

Bash syntax and the [smoke tests](tests/smoke.sh) were checked in the development environment. The tests cover CLI and menu behavior, host and fixture-based distribution detection, dependency errors, simulated package commands, confirmation and temporary file backups. ShellCheck was unavailable. Package availability and clean installs on the listed targets were not verified for v0.1. No privileged installation ran during validation.

## Project layout

- [penguin.sh](penguin.sh) provides the menu and CLI.
- [core/](core/) contains shared functions, logging, distribution detection, validation, package operations and file backups.
- [scripts/post-install/](scripts/post-install/) contains the Ubuntu and Fedora installers.
- [tests/](tests/) contains the unprivileged smoke suite. Run it with `bash tests/smoke.sh`.
- [docs/](docs/) contains compatibility entry points and the Brazilian Portuguese guide.

See the [changelog](CHANGELOG.md) for release details and the [MIT license](LICENSE) for terms. AI assistance was used to implement, document and validate v0.1.
