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

Instale o Git, caso ainda não esteja disponível, usando o comando da sua distribuição:

**Fedora:**

```bash
sudo dnf install git
```

**Ubuntu:**

```bash
sudo apt update
sudo apt install git
```

Depois, clone o repositório:

```bash
git clone https://github.com/kayo-willian/penguin-setup.git
cd penguin-setup
```

Escolha e execute apenas o comando da sua distribuição:

### Fedora 45 Workstation

```bash
bash docs/fedora.sh
```

### Ubuntu 26.04 LTS (amd64)

```bash
bash docs/ubuntu.sh
```

Execute como usuário comum com acesso ao `sudo`, sem usar `sudo` antes do comando. Digite `y` e pressione Enter para confirmar o início da instalação. Revise as transações de pacotes antes de confirmar; a instalação de codecs no Fedora pode substituir pacotes conflitantes.

**Validação:** sintaxe Bash e ShellCheck aprovados nos dois scripts. Disponibilidade de RPMs Fedora e aplicativos Flathub verificada; pacotes APT Ubuntu não totalmente verificados. Instalações limpas ainda não testadas.

Desenvolvido com auxílio do ChatGPT.
