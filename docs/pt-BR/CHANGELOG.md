# Histórico de alterações

[English](../../CHANGELOG.md)

## Não publicado

- Adicionados scripts Bash independentes e um gerador para manter a lógica alinhada ao toolkit. A tag v1.0.0 permanece intacta.

## v1.0.0 — Primeira versão estável

- Adicionados comandos de administração de contas locais, permissões, pacotes, serviços, armazenamento, backup de arquivos, timers de usuário e limpeza de cache.
- Adicionado gerenciamento de serviços por distribuição, edição de perfis do NetworkManager, WireGuard e Tailscale.
- Adicionados controles de firewall, configuração de OpenSSH e Fail2ban com validação antes da ativação, atualizações de segurança e auditorias locais.
- Adicionadas ferramentas de monitoramento e relatórios de diagnóstico do sistema.
- Adicionados Bats, GitHub Actions, testes de compatibilidade e de VMs descartáveis, Dependabot e abertura automática de issues.
- Adicionados guias de contribuição e políticas de manutenção automatizada em inglês e português.

## v0.2.0 — Pós-instalação

- Adicionado o módulo Debian 13. Os módulos Ubuntu 26.04 LTS e Fedora 45 passaram a oferecer perfis desktop, servidor e customizado.
- Adicionadas seleção de categorias, detecção automática do módulo, simulação e opções explícitas de atualização e integração de terceiros.
- As chaves do APT passaram a ficar restritas à fonte correspondente. Fontes existentes foram preservadas, com backup antes de alterar a configuração Flatpak do usuário.
- Corrigido o uso da versão detectada para montar o endereço do RPM Fusion no Fedora.
- Adicionados testes de regressão, com distinção entre verificação de índices e validação de uma instalação completa.

## v0.1.0 — Fundação

- Adoção do nome Penguin Scripts e documentação em inglês e português brasileiro.
- Menu interativo, CLI e detecção do sistema.
- Logs, requisitos, confirmação, operações APT e DNF e backups privados de arquivos.
- Migração dos instaladores Ubuntu e Fedora para módulos, com preservação dos comandos anteriores.
- Testes sem privilégios e documentação dos limites da validação.
