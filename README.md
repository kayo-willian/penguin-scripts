# Penguin Setup

[Português (Brasil)](README.pt-BR.md)

Personal Linux post-installation scripts for rebuilding my desktop environment after a fresh installation.

## Supported targets

- Fedora 45 Workstation
- Ubuntu 26.04 LTS (amd64)

## Features

- Networking and troubleshooting tools
- Development tools
- Docker, Podman and virtualisation
- Desktop applications
- Flatpak applications
- Multimedia codecs
- Distribution-specific repositories

## Usage

Clone the repository:

git clone https://github.com/kayo-willian/penguin-setup.git
cd penguin-setup

Run the appropriate script as a regular user:

- Fedora: `bash fedora.sh`
- Ubuntu: `bash ubuntu.sh`

Review package transactions before confirming them.
The Fedora codec installation may replace conflicting packages.

## Validation

- Bash syntax: passed on both scripts.
- ShellCheck: passed on both scripts.
- Fedora RPM availability: verified.
- Flathub application availability: verified.
- Ubuntu package availability: not fully verified.
- Full clean installation: not tested.

## License

MIT
