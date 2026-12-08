# Penguin Scripts — Guia de uso

[Início](README.md) · [English](../en/USAGE.md)

Consulte o README para instalar o Git, clonar o repositório e escolher a distribuição. Este guia reúne os detalhes técnicos dos módulos do projeto pessoal.

## Referência de comandos

Execute os exemplos a partir da raiz do repositório. Consulte a ajuda do próprio módulo para conferir argumentos aceitos. Os exemplos abaixo são de consulta ou simulação, não uma sequência obrigatória.

| Área | Caminho | Exemplo |
| --- | --- | --- |
| Pós-instalação: Debian | [scripts/post-install/debian.sh](../../scripts/post-install/debian.sh) | `./penguin.sh --run debian --profile server --dry-run` |
| Pós-instalação: Ubuntu | [scripts/post-install/ubuntu.sh](../../scripts/post-install/ubuntu.sh) | `./penguin.sh --run ubuntu --profile desktop --dry-run` |
| Pós-instalação: Fedora | [scripts/post-install/fedora.sh](../../scripts/post-install/fedora.sh) | `./penguin.sh --run fedora --profile desktop --dry-run` |
| Administração | [scripts/administration/manage.sh](../../scripts/administration/manage.sh) | `./penguin.sh --run admin storage` |
| Serviços | [scripts/services/manage.sh](../../scripts/services/manage.sh) | `./penguin.sh --run services plan nginx` |
| Redes | [scripts/networking/manage.sh](../../scripts/networking/manage.sh) | `./penguin.sh --run network profiles` |
| Segurança | [scripts/security/manage.sh](../../scripts/security/manage.sh) | `./penguin.sh --run security --dry-run ssh-harden` |
| Monitoramento | [scripts/monitoring/manage.sh](../../scripts/monitoring/manage.sh) | `./penguin.sh --run monitoring plan prometheus` |
| Diagnóstico | [scripts/diagnostics/report.sh](../../scripts/diagnostics/report.sh) | `./penguin.sh --run diagnostics report` |

### Operações disponíveis

- **Administração:** `users`, `groups`, `user-add`, `group-add`, `group-member`, `permissions`, `chmod`, `package-info`, `package-install`, `service-status`, `service-start`, `service-stop`, `storage`, `backup`, `restore`, `timers`, `schedule`, `unschedule`, `clean-cache`, `vacuum-journal`.
- **Serviços:** `plan`, `install`, `status`, `check`, `start`, `stop`; use o identificador do serviço, por exemplo `nginx` ou `openssh`.
- **Redes:** `interfaces`, `profiles`, `routes`, `dns-status`, `static-ip`, `dhcp`, `dns`, `route-add`, `vlan`, `diagnose`; ações WireGuard e Tailscale.
- **Segurança:** `install`, `nft-status`, `nft-apply`, `firewalld-status`, `firewalld-port`, `ufw-status`, `ufw-port`, `ssh-audit`, `ssh-harden`, `fail2ban-status`, `fail2ban-ssh`, `audit-permissions`, `audit-ports`, `audit-services`, `security-updates`.
- **Monitoramento:** `plan`, `install`, `status`, `start`, `stop`, `health`; componentes `prometheus`, `node-exporter`, `grafana`, `zabbix-agent`, `zabbix-server`.
- **Diagnóstico:** `system`, `capacity`, `disks`, `logs`, `report`.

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

## Segurança e validação da pós-instalação

O instalador apresenta um plano e pede `y` ou `Y` antes de usar sudo. Revise a transação no gerenciador de pacotes. A opção `--upgrade` inclui uma atualização do sistema e exige uma segunda confirmação, assim como habilitar o RPM Fusion. Alguns pacotes podem iniciar serviços ou exigir cadastro de chaves no Secure Boot. O Penguin Scripts não inicia serviços explicitamente, cria backup do sistema ou desfaz uma transação parcial.

A sintaxe Bash, o ShellCheck 0.11.0 e as duas [suítes de testes](../../tests/) passaram. Os testes usam arquivos de distribuição de teste e simulam sudo, APT, DNF e Flatpak. Os índices do [Debian](https://deb.debian.org/debian/dists/trixie/), [Ubuntu](https://archive.ubuntu.com/ubuntu/dists/resolute/) e [Fedora](https://dl.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/os/) listam os pacotes dos catálogos. A resolução de dependências do APT passou sem sudo para os perfis desktop e servidor e para uma seleção customizada de virtualização, containers e Flatpak no Debian e no Ubuntu, usando índices locais descartáveis e um estado de pacotes vazio. Nenhum plano servidor simulado selecionou uma pilha gráfica. Os índices dos fornecedores listam os pacotes opcionais APT e RPM, e o Flathub disponibiliza metadados dos cinco aplicativos configurados. Os perfis desktop e servidor passaram em convidados limpos Debian, Ubuntu e Fedora. Os testes de instalação privilegiada foram executados em VMs descartáveis. Transações reais com repositórios opcionais de terceiros e hardware físico ficam fora dessa matriz.

## Administração, serviços e monitoramento

A versão estável adiciona módulos para as áreas restantes. Use `--list` e o `--help` de cada módulo para ver todos os comandos. Em operações que alteram o sistema, coloque `--dry-run` imediatamente antes da ação.

```bash
./penguin.sh --run admin storage
./penguin.sh --run admin --dry-run group-add operadores
./penguin.sh --run admin backup ./config.conf ./backups-existentes
./penguin.sh --run services plan nginx
./penguin.sh --run services --dry-run install apache
./penguin.sh --run network profiles
./penguin.sh --run network --dry-run vlan eth0 vlan20 20
./penguin.sh --run security --dry-run ssh-harden
./penguin.sh --run monitoring plan prometheus
./penguin.sh --run diagnostics report
```

| Módulo | Fluxo e limites |
| --- | --- |
| Administração | Consulte ou gerencie contas locais, grupos, modos de acesso, pacotes, serviços systemd e uso de disco. Backup e restauração operam em arquivos individuais. O agendamento usa um timer transitório de usuário, que pode desaparecer ao sair da sessão ou reiniciar. A limpeza cobre cache de pacotes e retenção do journal arquivado. |
| Serviços | Instale, consulte, valide, inicie e pare OpenSSH, Nginx, Apache, Samba, NFS, BIND, Kea, MariaDB, PostgreSQL, Docker e o socket de usuário do Podman. O toolkit usa a configuração da distribuição. Prepare antes os parâmetros locais de DNS, DHCP, compartilhamento e banco de dados. PostgreSQL no Fedora pode exigir inicialização do cluster. |
| Rede | Configure perfis persistentes do NetworkManager para IPv4, DNS, rotas e VLANs. O módulo faz backup dos perfis existentes. As mudanças ficam preparadas até a ativação, que pode interromper a conexão. WireGuard usa um perfil confiável de `wg-quick` do sistema. O Tailscale pede autenticação e conecta sem aceitar DNS ou rotas de sub-rede. |
| Segurança | Audite permissões, portas locais em escuta e serviços systemd. Faça backup do estado do firewall e confirme qual gerenciador o controla antes de editar. Os arquivos de SSH e Fail2ban passam por validação antes de uma recarga pelo operador. No APT, a atualização segue a política do unattended-upgrades local. O DNF seleciona os avisos de segurança. |
| Monitoramento e diagnóstico | Instale e consulte Prometheus, Node Exporter, Grafana e Zabbix. A instalação de Grafana via APT habilita a fonte assinada do fornecedor após confirmação. Configure autenticação, coleta, controle de acesso e inicialização do banco Zabbix antes de expor serviços. Os relatórios saem em stdout. Revise detalhes operacionais antes de compartilhar. |

Os backups de configuração do sistema ficam em `/var/backups/penguin-scripts`, com acesso de root. Revise o backup e use a ferramenta responsável para restaurar uma configuração privilegiada. Iniciar um serviço altera seu estado atual. Os pacotes da distribuição podem habilitar ou iniciar serviços durante a instalação.

O [guia de contribuição](CONTRIBUTING.md) descreve as verificações de compatibilidade, os testes em VMs, as issues automáticas e os critérios de publicação.

A v1.0.0 passou localmente pelo ShellCheck, pela verificação de sintaxe, pelas suítes de verificação e de pós-instalação e pelos 13 testes Bats. Alterações reais em firewalls, SSH, NetworkManager e serviços de produção ficaram fora dos testes locais. O [roadmap](ROADMAP.md) registra o escopo concluído e as evidências da versão estável.


## Scripts independentes

Para executar um único arquivo, consulte o [guia standalone](../../standalone/README.md). Não é necessário clonar o toolkit.
