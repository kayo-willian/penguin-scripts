# Roadmap do Penguin Scripts

[English](../../ROADMAP.md)

## v0.1 — Fundação

- [x] Identidade e estrutura modular
- [x] Documentação bilíngue, ponto de entrada e menu interativo
- [x] Detecção de distribuição e funções compartilhadas
- [x] Tratamento de erros, logs, backup e confirmação

## v0.2 — Pós-instalação

- [x] Módulos Debian, Ubuntu e Fedora
- [x] Categorias de pacotes, perfis desktop e servidor e seleção manual
- [x] Repositórios adicionais opcionais
- [x] Validação de ponta a ponta em instalações limpas de Debian, Ubuntu e Fedora

Os catálogos e as integrações foram conferidos nos índices de origem. Os fluxos do instalador também foram testados com comandos simulados.

## v0.3 — Administração do sistema

Os itens marcados indicam comandos implementados. A seção de estabilidade registra as verificações ao vivo ainda pendentes.

- [x] Usuários e grupos
- [x] Permissões
- [x] Pacotes
- [x] Serviços systemd
- [x] Consulta de armazenamento
- [x] Backup e restauração de arquivos
- [x] Agendamento de tarefas
- [x] Limpeza do sistema

## v0.4 — Serviços

- [x] OpenSSH
- [x] Nginx
- [x] Apache HTTP Server
- [x] Samba
- [x] NFS
- [x] BIND9
- [x] Kea DHCP
- [x] MariaDB
- [x] PostgreSQL
- [x] Docker
- [x] Podman

## v0.5 — Rede

- [x] Interfaces de rede
- [x] IP estático
- [x] DNS
- [x] Rotas
- [x] VLANs
- [x] Diagnóstico de conectividade
- [x] WireGuard
- [x] Tailscale

## v0.6 — Segurança

- [x] nftables
- [x] firewalld
- [x] UFW
- [x] Hardening do SSH
- [x] Fail2ban
- [x] Auditoria de permissões
- [x] Atualizações de segurança
- [x] Auditoria de portas e serviços

## v0.7 — Monitoramento e diagnóstico

- [x] Informações do sistema e do hardware
- [x] CPU e memória
- [x] Discos
- [x] Análise de logs
- [x] Prometheus
- [x] Node Exporter
- [x] Grafana
- [x] Zabbix
- [x] Relatórios de diagnóstico

## v1.0 — Manutenção e estabilização

- [x] GitHub Actions
- [x] Dependabot
- [x] ShellCheck e Bats
- [x] Testes automatizados em Debian, Ubuntu e Fedora
- [x] Testes básicos de serviços em máquinas virtuais
- [x] Abertura automática de issues em caso de falhas
- [x] Avaliação de Copilot e agentes de IA para manutenção
- [x] Política de revisão de alterações automatizadas
- [x] Documentação de contribuição e manutenção
- [x] Verificar fluxos privilegiados representativos em convidados limpos, incluindo backup e recuperação de configuração
- [x] Publicar a primeira versão estável

A [matriz de serviços](https://github.com/kayo-willian/penguin-scripts/actions/runs/48084488009) aprovou as verificações de OpenSSH e Nginx no Debian, Ubuntu e Fedora. A [matriz de instalações limpas](https://github.com/kayo-willian/penguin-scripts/actions/runs/48083871364) aprovou os perfis desktop e servidor nas três distribuições. O hardening do SSH, o backup e a recuperação foram testados em convidados descartáveis.
