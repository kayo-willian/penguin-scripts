# Penguin Scripts

[English](../../README.md)

Penguin Scripts é um toolkit em Bash para automação e administração de sistemas GNU/Linux. A v0.2 tem foco na pós-instalação por perfis e categorias de pacotes.

| Distribuição-alvo | Arquitetura conferida nos índices de pacotes |
| --- | --- |
| Debian 13 (Trixie) | amd64 |
| Ubuntu 26.04 LTS (Resolute) | amd64 |
| Fedora 45 | x86_64 em edições com DNF |

## Início rápido

Instale Git e Bash pelo gerenciador da distribuição, se necessário. Clone e execute como usuário comum. A instalação de pacotes do sistema exige sudo, APT ou DNF e acesso aos repositórios selecionados. Algumas categorias no Ubuntu podem exigir Universe ou Multiverse habilitados.

```bash
git clone https://github.com/kayo-willian/penguin-scripts.git
cd penguin-scripts
./penguin.sh
./penguin.sh --system
./penguin.sh --list
./penguin.sh --run auto --help
./penguin.sh --run auto --profile desktop --dry-run
./penguin.sh --run debian --profile server
./penguin.sh --run ubuntu --category development --category containers --dry-run
./penguin.sh --run fedora --category multimedia --repo rpmfusion --dry-run
```

`auto` escolhe o módulo pela distribuição detectada. Os módulos nomeados também conferem a versão e arquitetura em execução. Para executar diretamente, use, por exemplo, `bash scripts/post-install/debian.sh` com as mesmas opções. Os comandos anteriores, `bash docs/ubuntu.sh` e `bash docs/fedora.sh`, abrem a seleção de perfil e aceitam as mesmas opções.

## Perfis e categorias

| Perfil | Categorias |
| --- | --- |
| `desktop` | Ferramentas essenciais (`essential`), administração (`administration`), redes e diagnóstico (`networking`), desenvolvimento (`development`), segurança (`security`), aplicativos de desktop (`desktop`) e multimídia (`multimedia`). |
| `server` | `essential`, `administration` e `networking`. Omite recomendações do APT e dependências fracas do DNF. |
| `custom` | Qualquer uma das categorias anteriores, além de virtualização (`virtualization`), containers (`containers`) e Flatpak (`flatpak`). |

Repita `--category NOME` para escolher mais de uma categoria. Categorias informadas na CLI selecionam o perfil `custom` por padrão. Sem perfil ou categorias, o instalador pede a seleção do perfil. Deixe a seleção em branco ou encerre a entrada para cancelar. `--dry-run` mostra o plano sem executar sudo, atualizar índices, configurar repositórios ou instalar pacotes.

## Repositórios opcionais

- Repita `--repo docker`, `--repo tailscale`, `--repo vscode` ou `--repo mullvad` para habilitar o repositório do fornecedor e instalar seus pacotes. Integrações gráficas ficam indisponíveis no perfil servidor.
- No Fedora, `--repo rpmfusion` adiciona codecs para `multimedia` e pacotes do VirtualBox para `virtualization`, conforme a seleção. O plano padrão do Fedora usa FFmpeg Free. A integração com RPM Fusion não força a substituição do FFmpeg.
- A categoria `flatpak` instala o Flatpak e habilita o Flathub com assinatura para o usuário atual. Antes de adicionar o remoto quando já existe uma configuração do Flatpak, o instalador copia o arquivo para `${XDG_STATE_HOME:-$HOME/.local/state}/penguin-scripts/backups`.

As integrações APT usam uma chave exclusiva por fonte. O DNF verifica as assinaturas dos pacotes e usa as chaves do RPM Fusion distribuídas pelo pacote `distribution-gpg-keys` do Fedora. Arquivos de fontes APT e DNF existentes são preservados. Se um pacote não tiver candidato, revise as fontes existentes e as que foram desabilitadas manualmente. As integrações APT externas exigem que `curl` já esteja instalado.

## Alterações no sistema e validação

O instalador apresenta um plano e pede `y` ou `Y` antes de usar sudo. Revise a transação no gerenciador de pacotes. A opção `--upgrade` inclui uma atualização do sistema e exige uma segunda confirmação, assim como habilitar o RPM Fusion. Alguns pacotes podem iniciar serviços ou exigir cadastro de chaves no Secure Boot. O Penguin Scripts não inicia serviços explicitamente, cria backup do sistema ou desfaz uma transação parcial.

A sintaxe Bash, o ShellCheck 0.11.0 e as duas [suítes de testes](../../tests/) passaram. Os testes usam arquivos de distribuição de teste e simulam sudo, APT, DNF e Flatpak. Os índices do [Debian](https://deb.debian.org/debian/dists/trixie/), [Ubuntu](https://archive.ubuntu.com/ubuntu/dists/resolute/) e [Fedora](https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/os/) listam os pacotes dos catálogos. A resolução de dependências do APT passou sem sudo para os perfis desktop e servidor e para uma seleção customizada de virtualização, containers e Flatpak no Debian e no Ubuntu, usando índices locais descartáveis e um estado de pacotes vazio. Nenhum plano servidor simulado selecionou uma pilha gráfica. Os índices dos fornecedores listam os pacotes opcionais APT e RPM, e o Flathub disponibiliza metadados dos cinco aplicativos configurados. Nenhuma instalação privilegiada foi executada. Instalações limpas, transações de terceiros, hardware e compatibilidade de ponta a ponta seguem sem validação.

## Estrutura do projeto

- [penguin.sh](../../penguin.sh) fornece o menu e a CLI.
- [core/](../../core/) reúne detecção, validação, operações de pacotes, logs e backup de arquivos.
- [scripts/post-install/](../../scripts/post-install/) reúne os catálogos e o instalador compartilhado.
- [docs/](../../docs/) contém os atalhos legados e este guia.

Consulte o [roadmap](../../ROADMAP.md), o [changelog](../../CHANGELOG.md) e a [licença MIT](../../LICENSE). Houve assistência de IA na implementação, documentação e validação.
