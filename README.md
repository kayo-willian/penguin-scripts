<div align="center">

# Penguin Setup

Personal Linux desktop post-installation scripts.

![Bash](https://img.shields.io/badge/Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)
![Fedora 45](https://img.shields.io/badge/Fedora-45-294172?style=flat-square&logo=fedora&logoColor=white)
![Ubuntu 26.04 LTS](https://img.shields.io/badge/Ubuntu-26.04%20LTS-E95420?style=flat-square&logo=ubuntu&logoColor=white)
[![License: MIT](https://img.shields.io/badge/License-MIT-2563EB?style=flat-square)](LICENSE)

[Português (Brasil)](docs/pt-BR/README.md)

</div>

## Quick start

Install Git if it is not already available, using the command for your distribution:

**Fedora:**

```bash
sudo dnf install git
```

**Ubuntu:**

```bash
sudo apt update
sudo apt install git
```

Then clone the repository:

```bash
git clone https://github.com/kayo-willian/penguin-setup.git
cd penguin-setup
```

Choose and run only the command for your distribution:

### Fedora 45 Workstation

```bash
bash docs/fedora.sh
```

### Ubuntu 26.04 LTS (amd64)

```bash
bash docs/ubuntu.sh
```

Run as a regular user with `sudo` access, without prefixing the command with `sudo`. Type `y` and press Enter to confirm installation. Review package transactions before confirming; Fedora's codec installation may replace conflicting packages.

**Validation:** Bash syntax and ShellCheck passed on both scripts. Fedora RPM and Flathub availability checked; Ubuntu APT availability not fully verified. Clean installations have not been tested.

Developed with ChatGPT assistance.
