# Changelog

[Português (Brasil)](docs/pt-BR/CHANGELOG.md)

## Unreleased

- Added standalone Bash scripts and a generator to keep their logic aligned with the toolkit. The v1.0.0 tag remains unchanged.

## v1.0.0 — First stable release

- Added administration commands for local accounts, permissions, packages, services, storage, per-file backups, user timers and cache cleanup.
- Added distribution-aware service management, NetworkManager profile changes, WireGuard and Tailscale operations.
- Added firewall controls, staged OpenSSH and Fail2ban settings, security updates and local audits.
- Added monitoring tools and read-only system and diagnostic reports.
- Added Bats, GitHub Actions compatibility and disposable VM workflows, Dependabot and issue reporting.
- Added English and Brazilian Portuguese contributing and automated maintenance policies.

## v0.2.0 — Post-installation

- Added the Debian 13 module and evolved the Ubuntu 26.04 LTS and Fedora 45 installers with desktop, server and custom profiles.
- Added category selection, automatic module selection, installation previews and explicit upgrade and third-party options.
- Scoped APT signing keys to each repository, preserved existing source files and added a backup before changing an existing user Flatpak configuration.
- Fixed Fedora RPM Fusion release resolution to use the detected distribution version.
- Added regression tests and documented the distinction between package index checks and end-to-end installation validation.

## v0.1.0 — Foundation

- Adopted the Penguin Scripts name and documented the project in English and Brazilian Portuguese.
- Added the interactive menu, command-line module dispatch and system detection.
- Added shared logging, prerequisite checks, confirmation, APT and DNF operations, and private file backups.
- Moved the Ubuntu and Fedora desktop post-installers into modules and kept their original entry points.
- Added unprivileged smoke tests and documented the validation limits in the [README](README.md).
