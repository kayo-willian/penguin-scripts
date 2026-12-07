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

```bash
git clone https://github.com/kayo-willian/penguin-setup.git
cd penguin-setup
```

| Target | Command |
| --- | --- |
| Fedora 45 Workstation | `bash docs/fedora.sh` |
| Ubuntu 26.04 LTS (amd64) | `bash docs/ubuntu.sh` |

Run only the script for your distribution as a regular user. Review package transactions before confirming; Fedora's codec installation may replace conflicting packages.

**Validation:** Bash syntax and ShellCheck passed on both scripts. Fedora RPM and Flathub availability checked; Ubuntu APT availability not fully verified. Clean installations have not been tested.

Developed with ChatGPT assistance.
