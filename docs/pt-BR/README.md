<div align="center">

# Penguin Scripts

**Minha central pessoal de scripts para GNU/Linux**

Pós-instalação · Administração · Serviços · Redes · Segurança · Monitoramento

[![Release](https://img.shields.io/github/v/release/kayo-willian/penguin-scripts?style=flat-square)](https://github.com/kayo-willian/penguin-scripts/releases/latest)
[![Compatibility](https://github.com/kayo-willian/penguin-scripts/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/kayo-willian/penguin-scripts/actions/workflows/ci.yml)
[![Bash](https://img.shields.io/badge/Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)](../../penguin.sh)
[![License: MIT](https://img.shields.io/badge/License-MIT-2563EB?style=flat-square)](../../LICENSE)

[English](../../README.md) · **Português (Brasil)**

</div>

## Sobre

O Penguin Scripts é um **projeto pessoal e de código aberto**. Reúne scripts que preparo para reutilizar nos meus próprios computadores, servidores e ambientes de laboratório GNU/Linux, em vez de repetir configurações manualmente. O código é compartilhado sob a licença MIT para consulta, adaptação e uso por outras pessoas.

Não é uma solução corporativa de gerenciamento nem promete compatibilidade universal. Revise as operações antes de executá-las, especialmente em sistemas com dados importantes.

## Distribuições-alvo

| Distribuição | Arquitetura | Script de pós-instalação |
| --- | --- | --- |
| Debian 13 (Trixie) | amd64 | [debian.sh](../../scripts/post-install/debian.sh) |
| Ubuntu 26.04 LTS (Resolute) | amd64 | [ubuntu.sh](../../scripts/post-install/ubuntu.sh) |
| Fedora 45 (edições com DNF) | x86_64 | [fedora.sh](../../scripts/post-install/fedora.sh) |

A [v1.0.0](https://github.com/kayo-willian/penguin-scripts/releases/tag/v1.0.0) é a primeira versão estável. Perfis desktop e servidor foram testados em VMs limpas das três distribuições. Consulte os limites da validação abaixo.

## Começando do zero

### 1. Instale os requisitos

Em um terminal, execute apenas o comando correspondente à sua distribuição. É necessário acesso à internet e, para instalação de pacotes e mudanças administrativas, uma conta com acesso ao sudo.

**Debian / Ubuntu**

```bash
sudo apt update
sudo apt install git bash
```

**Fedora**

```bash
sudo dnf install git bash
```

### 2. Clone o repositório

```bash
git clone https://github.com/kayo-willian/penguin-scripts.git
cd penguin-scripts
```

Para usar exatamente o código da release validada, em vez da main atual, execute opcionalmente:

```bash
git checkout v1.0.0
```

Todos os comandos seguintes partem da raiz do repositório.

### 3. Confira o ambiente e abra o menu

```bash
./penguin.sh --version
./penguin.sh --system
./penguin.sh --list
./penguin.sh
```

Os executáveis já possuem permissão de execução no Git. Se necessário, use `bash penguin.sh` no lugar de `./penguin.sh`. Não execute todo o toolkit com sudo: os módulos solicitam privilégios quando necessário. O menu permite escolher o perfil de pós-instalação; as demais opções exibem a ajuda de cada módulo.

### 4. Execute o instalador correto

Primeiro, simule a instalação:

```bash
./penguin.sh --run auto --profile desktop --dry-run
```

Para aplicar, revise a lista e remova `--dry-run`. Se preferir executar o script diretamente, escolha **somente** a linha da sua distribuição:

```bash
# Debian 13
bash scripts/post-install/debian.sh --profile desktop

# Ubuntu 26.04 LTS
bash scripts/post-install/ubuntu.sh --profile desktop

# Fedora 45
bash scripts/post-install/fedora.sh --profile desktop
```

Troque `desktop` por `server` para um servidor, ou use `--profile custom` para selecionar as categorias. A escolha automática `--run auto` detecta a distribuição; os instaladores nomeados validam a versão e arquitetura. A atualização completa do sistema é opcional (`--upgrade`).

## Perfis e integrações

| Perfil | Finalidade |
| --- | --- |
| `desktop` | Essenciais, administração, redes, desenvolvimento, segurança, aplicativos gráficos e multimídia |
| `server` | Essenciais, administração e redes; sem recomendações APT ou dependências fracas DNF |
| `custom` | Seleção por categoria, incluindo virtualização, containers e Flatpak |

```bash
./penguin.sh --run auto --category development --category containers --dry-run
```

As integrações Docker, Tailscale, VS Code, Mullvad Browser e RPM Fusion (somente Fedora) são opcionais. Flatpak/Flathub também é opcional. Consulte o [guia completo](USAGE.md) para categorias, repositórios, requisitos e exemplos.

## Catálogo de scripts

Cada módulo pode ser chamado pela CLI ou executado diretamente com Bash. Clique no caminho para consultar o código.

| Área | Arquivo | Comando de ajuda |
| --- | --- | --- |
| Pós-instalação: Debian | [`scripts/post-install/debian.sh`](../../scripts/post-install/debian.sh) | `./penguin.sh --run debian --help` |
| Pós-instalação: Ubuntu | [`scripts/post-install/ubuntu.sh`](../../scripts/post-install/ubuntu.sh) | `./penguin.sh --run ubuntu --help` |
| Pós-instalação: Fedora | [`scripts/post-install/fedora.sh`](../../scripts/post-install/fedora.sh) | `./penguin.sh --run fedora --help` |
| Administração | [`scripts/administration/manage.sh`](../../scripts/administration/manage.sh) | `./penguin.sh --run admin --help` |
| Serviços | [`scripts/services/manage.sh`](../../scripts/services/manage.sh) | `./penguin.sh --run services --help` |
| Redes | [`scripts/networking/manage.sh`](../../scripts/networking/manage.sh) | `./penguin.sh --run network --help` |
| Segurança | [`scripts/security/manage.sh`](../../scripts/security/manage.sh) | `./penguin.sh --run security --help` |
| Monitoramento | [`scripts/monitoring/manage.sh`](../../scripts/monitoring/manage.sh) | `./penguin.sh --run monitoring --help` |
| Diagnóstico | [`scripts/diagnostics/report.sh`](../../scripts/diagnostics/report.sh) | `./penguin.sh --run diagnostics --help` |

Exemplos de consulta ou simulação:

```bash
./penguin.sh --run admin storage
./penguin.sh --run services plan nginx
./penguin.sh --run network profiles
./penguin.sh --run security --dry-run ssh-harden
./penguin.sh --run monitoring plan prometheus
./penguin.sh --run diagnostics report
```

Exemplo de execução direta de um módulo:

```bash
bash scripts/services/manage.sh plan nginx
```

Nos módulos administrativos, de serviços, rede, segurança e monitoramento, coloque `--dry-run` antes da ação quando ela modificar o sistema. O guia detalhado explica as operações e limites de cada módulo.

Os arquivos `scripts/post-install/post-install.sh`, `scripts/post-install/repositories.sh` e os arquivos de `core/` são bibliotecas compartilhadas, não comandos independentes. Os atalhos antigos `docs/ubuntu.sh` e `docs/fedora.sh` continuam disponíveis.

## Estrutura do repositório

```text
penguin-scripts/
├── penguin.sh             # CLI / menu
├── core/                  # Shared libraries / bibliotecas
├── scripts/
│   ├── post-install/      # Debian, Ubuntu, Fedora
│   ├── administration/
│   ├── services/
│   ├── networking/
│   ├── security/
│   ├── monitoring/
│   └── diagnostics/
├── docs/
│   ├── en/                # Detailed English guide
│   ├── pt-BR/             # Documentação em português
│   ├── ubuntu.sh          # Legacy launcher / atalho legado
│   └── fedora.sh          # Legacy launcher / atalho legado
├── tests/                 # Local checks and VM tests
├── .github/               # Workflows and Dependabot
├── README.md
├── ROADMAP.md
├── CHANGELOG.md
├── CONTRIBUTING.md
└── LICENSE
```

## Segurança e validação

> [!IMPORTANT]
> Revise as operações e mantenha backups próprios. O toolkit pode instalar pacotes, alterar configurações e afetar serviços ou conectividade. Uma simulação não substitui um teste em VM. Não há backup integral nem rollback automático de transações. Backups privilegiados de configuração ficam em `/var/backups/penguin-scripts`.

| Evidência da v1.0.0 | Resultado |
| --- | --- |
| [Compatibilidade — commit da release](https://github.com/kayo-willian/penguin-scripts/actions/runs/48091690905) | Debian, Ubuntu e Fedora; sintaxe Bash, ShellCheck e 13 testes Bats |
| [Pós-instalação em VMs limpas](https://github.com/kayo-willian/penguin-scripts/actions/runs/48083871364) | Seis VMs, perfis desktop e servidor |
| [Testes de serviços em VMs](https://github.com/kayo-willian/penguin-scripts/actions/runs/48087714279) | OpenSSH, Nginx, hardening, backup e recuperação de SSH |

As matrizes de VMs foram executadas durante a estabilização, em commits anteriores à tag final; o CI de compatibilidade foi executado no commit publicado. Hardware físico, transações reais com repositórios opcionais de terceiros e todos os demais fluxos privilegiados não foram integralmente validados. O suporte é limitado às arquiteturas e distribuições indicadas.

## Documentação e manutenção

| Documento | Conteúdo |
| --- | --- |
| [Guia de uso](USAGE.md) | Perfis, repositórios, comandos e limites técnicos |
| [Roadmap](ROADMAP.md) | Escopo concluído da v1.0 |
| [Changelog](CHANGELOG.md) | Histórico das versões |
| [Contribuição e manutenção](CONTRIBUTING.md) | Testes, automações e revisão humana |
| [GitHub Actions](https://github.com/kayo-willian/penguin-scripts/actions) | Resultados e manutenção contínua |
| [Licença MIT](../../LICENSE) | Termos de uso |

Dependabot propõe atualizações de GitHub Actions; falhas dos workflows aplicáveis podem abrir ou atualizar issues. Alterações propostas por agentes de IA exigem revisão humana. Houve assistência de IA na implementação, documentação e validação do projeto.
