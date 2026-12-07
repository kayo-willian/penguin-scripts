# Documentação

[Início](../README.pt-BR.md) · [English](README.md)

## Escopo

O Penguin Setup reconstrói meu ambiente desktop Linux após uma instalação limpa. A seleção parte do inventário da minha estação Fedora, não de um conjunto genérico de programas. Instala pacotes, não arquivos pessoais, credenciais, configurações de aplicativos ou scripts locais personalizados.

## Instalação

Consulte o [início rápido](../README.pt-BR.md). Os scripts exigem um usuário comum com acesso ao sudo e conexão à Internet. Ambos verificam a distribuição e a versão, solicitam confirmação, atualizam o sistema e configuram os repositórios antes de instalar as ferramentas selecionadas. O Ubuntu também verifica a arquitetura amd64.

## Seleção de software

| Área | Componentes |
| --- | --- |
| Redes | Nmap, Ncat, tcpdump, traceroute, MTR, utilitários DNS, whois, ethtool, net-tools, iproute, ping, curl, wget, cliente OpenSSH, Wireshark, Tailscale |
| Desenvolvimento | Git, GitHub CLI, Python, pip, pipx, Node.js, npm, GCC, G++, Make, ShellCheck, Flatpak Builder, Go, Rust, Cargo, Clippy, Rustfmt |
| Utilitários de sistema | Fastfetch, btop, htop, inxi, tree, rsync, lsof, plocate, smartmontools, ExifTool, GDAL, dos2unix, compsize, zip, unzip, usbutils, pciutils |
| Desktop | Firefox, Mullvad Browser, VS Code, VirtualBox, OBS Studio, KeePassXC, LibreOffice, VLC, Transmission |
| Containers | Docker CE, Docker CLI, containerd.io, Buildx, Compose, Podman, Toolbox |
| Multimídia | FFmpeg e plugins GStreamer específicos da distribuição |

Os seguintes aplicativos são instalados para todo o sistema pelo Flathub:

- `cc.arduino.IDE2` - Arduino IDE 2
- `com.discordapp.Discord` - Discord
- `com.mattjakeman.ExtensionManager` - Extension Manager
- `md.obsidian.Obsidian` - Obsidian
- `org.nickvision.tubeconverter` - Parabolic

## Particularidades das distribuições

| Fedora 45 Workstation | Ubuntu 26.04 LTS (amd64) |
| --- | --- |
| DNF e RPM Fusion Free/Nonfree | APT e Universe/Multiverse |
| Firefox RPM | Firefox Snap |
| VirtualBox e akmod | VirtualBox e DKMS |
| Pacote Dash to Dock; ativação manual | Preserva o Ubuntu Dock existente |

Ambos configuram os repositórios do Docker, Microsoft VS Code, Mullvad e Tailscale quando ainda não definidos. O Fedora pode substituir pacotes FFmpeg conflitantes usando `--allowerasing` do DNF; revise a transação. O Ubuntu usa `--no-remove` do APT e interrompe a transação caso seja necessária alguma remoção.

## Após a instalação

- Encerre a sessão ou reinicie, se necessário. No Fedora, ative o Dash to Dock pelo Extension Manager.
- O VirtualBox pode exigir assinatura de módulos com Secure Boot ativo.
- O Fedora não habilita explicitamente os serviços Docker e Tailscale. No Ubuntu, os pacotes podem iniciar serviços durante a instalação. Caso necessário, habilite-os deliberadamente com `sudo systemctl enable --now docker` ou `sudo systemctl enable --now tailscaled`.
- Execute `sudo tailscale up` somente quando desejar conectar o dispositivo à sua rede Tailscale.

## Validação

| Verificação | Status |
| --- | --- |
| Sintaxe Bash (`bash -n`) | Aprovada nos dois scripts |
| ShellCheck | Aprovado nos dois scripts |
| Disponibilidade de RPMs Fedora | Todos os nomes consultados encontrados nos repositórios da estação Fedora |
| Disponibilidade no Flathub | Os cinco IDs de aplicativos foram encontrados |
| Disponibilidade dos pacotes APT Ubuntu | Não totalmente verificada |
| Instalação completa em sistema limpo | Não testada |

As verificações foram realizadas na estação Fedora existente em 7 de dezembro de 2026. A disponibilidade nos repositórios não comprova a resolução conjunta de dependências nem o sucesso da instalação limpa. Não foi realizado teste de instalação em máquina virtual.

## Desenvolvimento

Os scripts foram desenvolvidos com auxílio do ChatGPT a partir da minha seleção confirmada de programas. Executei localmente os comandos de validação registrados. O projeto é pessoal e propositalmente pequeno; não é uma ferramenta genérica de provisionamento.

[Licença MIT](../LICENSE)
