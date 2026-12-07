<div align="center">

# Penguin Setup

Scripts pessoais de pós-instalação do desktop Linux.

![Bash](https://img.shields.io/badge/Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)
![Fedora 45](https://img.shields.io/badge/Fedora-45-294172?style=flat-square&logo=fedora&logoColor=white)
![Ubuntu 26.04 LTS](https://img.shields.io/badge/Ubuntu-26.04%20LTS-E95420?style=flat-square&logo=ubuntu&logoColor=white)
[![License: MIT](https://img.shields.io/badge/License-MIT-2563EB?style=flat-square)](../../LICENSE)

[English](../../README.md)

</div>

## Início rápido

```bash
git clone https://github.com/kayo-willian/penguin-setup.git
cd penguin-setup
```

| Sistema-alvo | Comando |
| --- | --- |
| Fedora 45 Workstation | `bash docs/fedora.sh` |
| Ubuntu 26.04 LTS (amd64) | `bash docs/ubuntu.sh` |

Execute apenas o script da sua distribuição como usuário comum. Revise as transações de pacotes antes de confirmar; a instalação de codecs no Fedora pode substituir pacotes conflitantes.

**Validação:** sintaxe Bash e ShellCheck aprovados nos dois scripts. Disponibilidade de RPMs Fedora e aplicativos Flathub verificada; pacotes APT Ubuntu não totalmente verificados. Instalações limpas ainda não testadas.

Desenvolvido com auxílio do ChatGPT.
