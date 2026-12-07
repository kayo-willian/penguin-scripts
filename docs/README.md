# Documentation

[Home](../README.md) · [Português (Brasil)](README.pt-BR.md)

## Scope

Penguin Setup rebuilds my personal Linux desktop after a fresh installation. The selection comes from an inventory of my Fedora workstation, not a generic software bundle. It installs packages, not personal files, credentials, application settings or custom local scripts.

## Installation

See the [quick start](../README.md). The scripts require a regular user with sudo access and an internet connection. Both check the target distribution/version, request confirmation, update the system and configure package repositories before installing the selected tools. Ubuntu also checks the amd64 architecture.

## Software selection

| Area | Components |
| --- | --- |
| Networking | Nmap, Ncat, tcpdump, traceroute, MTR, DNS utilities, whois, ethtool, net-tools, iproute, ping, curl, wget, OpenSSH client, Wireshark, Tailscale |
| Development | Git, GitHub CLI, Python, pip, pipx, Node.js, npm, GCC, G++, Make, ShellCheck, Flatpak Builder, Go, Rust, Cargo, Clippy, Rustfmt |
| System utilities | Fastfetch, btop, htop, inxi, tree, rsync, lsof, plocate, smartmontools, ExifTool, GDAL, dos2unix, compsize, zip, unzip, usbutils, pciutils |
| Desktop | Firefox, Mullvad Browser, VS Code, VirtualBox, OBS Studio, KeePassXC, LibreOffice, VLC, Transmission |
| Containers | Docker CE, Docker CLI, containerd.io, Buildx, Compose, Podman, Toolbox |
| Multimedia | FFmpeg and distribution-specific GStreamer plugins |

The following applications are installed system-wide from Flathub:

- `cc.arduino.IDE2` - Arduino IDE 2
- `com.discordapp.Discord` - Discord
- `com.mattjakeman.ExtensionManager` - Extension Manager
- `md.obsidian.Obsidian` - Obsidian
- `org.nickvision.tubeconverter` - Parabolic

## Distribution-specific behavior

| Fedora 45 Workstation | Ubuntu 26.04 LTS (amd64) |
| --- | --- |
| DNF and RPM Fusion Free/Nonfree | APT and Universe/Multiverse |
| Firefox RPM | Firefox Snap |
| VirtualBox and akmod | VirtualBox and DKMS |
| Dash to Dock package; enable manually | Retains the existing Ubuntu Dock |

Both scripts configure the Docker, Microsoft VS Code, Mullvad and Tailscale repositories if not already defined. Fedora may replace conflicting FFmpeg packages using DNF's `--allowerasing`; review the transaction. Ubuntu uses APT's `--no-remove` and aborts if a transaction requires removals.

## After installation

- Log out or reboot if required. On Fedora, enable Dash to Dock with Extension Manager.
- VirtualBox may require module signing when Secure Boot is enabled.
- Fedora does not explicitly enable Docker or Tailscale services. Ubuntu packages may start services during installation. If needed, enable them deliberately with `sudo systemctl enable --now docker` or `sudo systemctl enable --now tailscaled`.
- Run `sudo tailscale up` only when ready to connect your device to your tailnet.

## Validation

| Check | Status |
| --- | --- |
| Bash syntax (`bash -n`) | Passed on both scripts |
| ShellCheck | Passed on both scripts |
| Fedora RPM availability | All queried package names found on the configured Fedora workstation |
| Flathub availability | All five application IDs found |
| Ubuntu APT availability | Not fully verified |
| End-to-end clean installation | Not tested |

The checks were performed on the existing Fedora workstation on December 7, 2026. Repository availability is not proof that all dependencies resolve together or that installation succeeds on a clean system. No virtual-machine installation test was performed.

## Development

The scripts were developed with ChatGPT assistance using my confirmed software selection. I ran the recorded local validation commands. The project is personal and intentionally small; it is not a general-purpose provisioning framework.

[MIT License](../LICENSE)
