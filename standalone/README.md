# Penguin Scripts — Standalone

[English README](../README.md) · [README em português](../docs/pt-BR/README.md)

Personal single-file Bash scripts. Download, inspect, grant permission, preview and run. No repository clone or test tooling is required. Native system commands and package repositories are still needed.

Scripts pessoais Bash em arquivo único. Baixe, leia, dê permissão, simule e execute. Não precisa clonar o repositório ou instalar ferramentas de teste. Comandos nativos e repositórios de pacotes continuam necessários.

## Catalog / Catálogo

| Area / Área | Scripts |
| --- | --- |
| Post-installation | [`post-install/debian.sh`](../standalone/post-install/debian.sh) · [`post-install/fedora.sh`](../standalone/post-install/fedora.sh) · [`post-install/ubuntu.sh`](../standalone/post-install/ubuntu.sh) |
| Services | [`services/apache.sh`](../standalone/services/apache.sh) · [`services/bind.sh`](../standalone/services/bind.sh) · [`services/docker.sh`](../standalone/services/docker.sh) · [`services/kea.sh`](../standalone/services/kea.sh) · [`services/mariadb.sh`](../standalone/services/mariadb.sh) · [`services/nfs.sh`](../standalone/services/nfs.sh) · [`services/nginx.sh`](../standalone/services/nginx.sh) · [`services/openssh.sh`](../standalone/services/openssh.sh) · [`services/podman.sh`](../standalone/services/podman.sh) · [`services/postgresql.sh`](../standalone/services/postgresql.sh) · [`services/samba.sh`](../standalone/services/samba.sh) |
| Networking | [`networking/manage.sh`](../standalone/networking/manage.sh) · [`networking/tailscale.sh`](../standalone/networking/tailscale.sh) · [`networking/wireguard.sh`](../standalone/networking/wireguard.sh) |
| Security | [`security/fail2ban.sh`](../standalone/security/fail2ban.sh) · [`security/firewall.sh`](../standalone/security/firewall.sh) · [`security/manage.sh`](../standalone/security/manage.sh) |
| Monitoring | [`monitoring/grafana.sh`](../standalone/monitoring/grafana.sh) · [`monitoring/node-exporter.sh`](../standalone/monitoring/node-exporter.sh) · [`monitoring/prometheus.sh`](../standalone/monitoring/prometheus.sh) · [`monitoring/zabbix-agent.sh`](../standalone/monitoring/zabbix-agent.sh) · [`monitoring/zabbix-server.sh`](../standalone/monitoring/zabbix-server.sh) · [`monitoring/zabbix.sh`](../standalone/monitoring/zabbix.sh) |
| Administration | [`administration/manage.sh`](../standalone/administration/manage.sh) |
| Diagnostics | [`diagnostics/report.sh`](../standalone/diagnostics/report.sh) |

## Example / Exemplo

```bash
curl -fL -o nginx.sh https://raw.githubusercontent.com/kayo-willian/penguin-scripts/main/standalone/services/nginx.sh
less nginx.sh
chmod +x nginx.sh
./nginx.sh --help
./nginx.sh --dry-run
./nginx.sh
```

- Targets / Alvos: Debian 13, Ubuntu 26.04 LTS, Fedora 45 (x86_64/amd64).
- Post-installation / Pós-instalação: `./debian.sh --profile server --dry-run` (use your distro / use sua distribuição).
- Services / Serviços: `./nginx.sh plan`, `./nginx.sh install`, `./nginx.sh check`, `./nginx.sh status`, `./nginx.sh start`, `./nginx.sh stop`.
- VPN: `./wireguard.sh --dry-run`, `./wireguard.sh up wg0` (existing trusted profile / perfil confiável existente).
- Firewall: `./firewall.sh --dry-run install nftables`; choose one manager / escolha um gerenciador.
- Fail2ban: `./fail2ban.sh --dry-run ssh` (stages configuration / prepara configuração).
- Monitoring / Monitoramento: `./grafana.sh plan`, `./zabbix.sh --dry-run server install`.
- General modules / Módulos gerais: `./manage.sh --help` (check which category you downloaded / confira qual categoria baixou); `./report.sh report`.

Review all changes before applying them; use a VM for unfamiliar privileged operations. Service scripts install packages and manage runtime state, not complete production configuration. Dry-run previews planned mutations; read-only actions may still query the system. Firewall and network changes may disrupt connectivity. No full-system rollback. Standalone files are derived from the stable toolkit, not part of the original v1.0.0 release tag.

Revise mudanças antes de aplicá-las; use uma VM para operações privilegiadas desconhecidas. Os scripts instalam pacotes e gerenciam o estado dos serviços, não configurações completas de produção. A simulação apresenta mudanças planejadas; ações de consulta podem acessar o sistema. Alterações de firewall e rede podem interromper a conexão. Não há rollback integral do sistema. A edição standalone deriva do toolkit estável, mas não integra a tag original v1.0.0.

## Maintenance / Manutenção

Generated from the canonical modules / Gerados a partir dos módulos originais:

```bash
node tools/generate-standalone.mjs
node tools/generate-standalone.mjs --check
bash tests/standalone.sh
```

Node.js and tests are maintainer tools only / Node.js e testes são ferramentas apenas de manutenção. Each file includes the MIT license notice / Cada arquivo inclui o aviso de licença MIT.
