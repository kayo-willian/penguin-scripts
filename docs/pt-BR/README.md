# Penguin Scripts

[English](../../README.md)

Penguin Scripts é um toolkit em Bash para automação e administração de sistemas GNU/Linux. A v0.1 estabelece a interface de linha de comando modular e as bibliotecas compartilhadas, além de manter os instaladores de pós-instalação de desktop existentes.

| Distribuição | Estado na v0.1 |
| --- | --- |
| Ubuntu 26.04 LTS (amd64) | Instalador de desktop existente disponível para esse alvo |
| Fedora 45 Workstation | Instalador de desktop existente disponível para esse alvo |
| Debian | Detecção da distribuição e integração com APT disponíveis. Pós-instalação planejada. |

Administração, serviços, rede, segurança, monitoramento e diagnóstico estão no [roadmap](../../ROADMAP.md).

## Início rápido

Instale Git e Bash pelo gerenciador de pacotes da distribuição, se necessário. Clone e execute como usuário comum.

```bash
git clone https://github.com/kayo-willian/penguin-scripts.git
cd penguin-scripts
./penguin.sh
./penguin.sh --help
./penguin.sh --version
./penguin.sh --list
./penguin.sh --system
```

Escolha o instalador correspondente ao seu desktop. Os módulos também funcionam de forma independente do menu.

```bash
./penguin.sh --run ubuntu
./penguin.sh --run fedora
bash scripts/post-install/ubuntu.sh
bash scripts/post-install/fedora.sh
```

Os comandos existentes `bash docs/ubuntu.sh` e `bash docs/fedora.sh` continuam funcionando.

## Alterações no sistema e validação

Os instaladores exigem acesso ao sudo e pedem confirmação com `y` ou `Y` antes de usá-lo. Eles atualizam o sistema, habilitam repositórios de terceiros e instalam pacotes e aplicativos de desktop. Revise cada transação do gerenciador de pacotes. A instalação de codecs no Fedora pode remover pacotes conflitantes, e alguns pacotes podem iniciar serviços. Leia o módulo e faça um backup do sistema antes de prosseguir. A biblioteca de backup de arquivos está disponível para quem desenvolve módulos. Os instaladores não fazem backup do sistema nem desfazem transações concluídas em caso de falha.

Os logs vão para a saída de erro padrão. O código de saída 2 indica argumentos inválidos, 3 indica requisito do sistema não atendido e 4 indica dependências ausentes. Recusar a confirmação ou encerrar a entrada no prompt cancela a instalação com código 0. Um comando do instalador que falhe pode retornar seu próprio código.

A sintaxe Bash e os [testes de verificação](../../tests/smoke.sh) foram conferidos no ambiente de desenvolvimento. Os testes cobrem CLI, menu, detecção da distribuição local e por arquivos de teste, dependências ausentes, comandos de pacotes simulados, confirmação e backup em arquivos temporários. ShellCheck estava indisponível. A disponibilidade de pacotes e as instalações limpas nos sistemas-alvo não foram verificadas para a v0.1. Nenhuma instalação privilegiada foi executada durante a validação.

## Estrutura do projeto

- [penguin.sh](../../penguin.sh) fornece o menu e a CLI.
- [core/](../../core/) reúne funções compartilhadas, logs, detecção, validação, operações de pacotes e backup de arquivos.
- [scripts/post-install/](../../scripts/post-install/) reúne os instaladores Ubuntu e Fedora.
- [tests/](../../tests/) contém os testes sem privilégios. Execute `bash tests/smoke.sh`.
- [docs/](../../docs/) contém atalhos de compatibilidade e este guia.

Consulte o [changelog](../../CHANGELOG.md) para os detalhes da versão e a [licença MIT](../../LICENSE) para os termos. Houve assistência de IA na implementação, documentação e validação da v0.1.
