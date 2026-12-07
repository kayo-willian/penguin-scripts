# Penguin Setup

[English](README.md)

Scripts pessoais de pós-instalação Linux para reconstruir meu ambiente desktop após uma instalação limpa.

## Sistemas-alvo

- Fedora 45 Workstation
- Ubuntu 26.04 LTS (amd64)

## Recursos

- Ferramentas de redes e diagnóstico
- Ferramentas de desenvolvimento
- Docker, Podman e virtualização
- Aplicativos desktop
- Aplicativos Flatpak
- Codecs multimídia
- Repositórios específicos de cada distribuição

## Utilização

Clone o repositório:

git clone https://github.com/kayo-willian/penguin-setup.git
cd penguin-setup

Execute o script correspondente como usuário comum:

- Fedora: `bash fedora.sh`
- Ubuntu: `bash ubuntu.sh`

Revise as transações de pacotes antes de confirmá-las.
A instalação de codecs no Fedora pode substituir pacotes conflitantes.

## Validação

- Sintaxe Bash: aprovada nos dois scripts.
- ShellCheck: aprovado nos dois scripts.
- Disponibilidade dos RPMs no Fedora: verificada.
- Disponibilidade dos aplicativos no Flathub: verificada.
- Disponibilidade dos pacotes Ubuntu: não totalmente verificada.
- Instalação completa em sistema limpo: não testada.

## Licença

MIT
