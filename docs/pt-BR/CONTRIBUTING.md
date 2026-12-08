# Como contribuir com o Penguin Scripts

[English](../../CONTRIBUTING.md)

Mantenha as alterações no escopo do roadmap e preserve a interface de linha de comando e os atalhos legados. Use Conventional Commits em inglês. Informe o resultado dos testes e as versões ou distribuições que ficaram sem validação.

## Verificações

Instale Bash, ShellCheck e Bats pela distribuição ou pelos projetos de origem. Execute as verificações como usuário comum.

```bash
bash tests/check.sh
```

A verificação de compatibilidade roda em containers Debian, Ubuntu e Fedora. O workflow Service VMs usa máquinas virtuais descartáveis e executa os daemons de rede dentro dos convidados. Acione o workflow Clean Post-install VMs para instalar os perfis desktop e servidor em convidados limpos separados. Execute testes privilegiados de instalação, rede e segurança em VMs descartáveis, longe de estações de trabalho e produção. O modo de simulação deve validar a entrada e apresentar as alterações sem pedir sudo nem modificar o estado. Sempre que possível, use diretórios temporários e simule os comandos privilegiados.

## Manutenção automatizada

O Dependabot propõe atualizações de GitHub Actions semanalmente. Falhas de compatibilidade e de VMs em envios para a `main` abrem ou atualizam uma issue com um token de job com permissão limitada a issues. O notificador fica inativo em pull requests. Mantenha segredos, diagnósticos e saídas de comandos sem revisão fora das issues e dos dados de teste.

| Assistente | Uso adequado | Revisão |
| --- | --- | --- |
| GitHub Copilot | Sugerir pequenas alterações em testes e documentação durante a edição | Revisar argumentos, aspas em Shell e efeitos colaterais. Foi avaliado como opção de fluxo, sem teste do produto. |
| Agentes de programação | Investigar falhas da CI e preparar mudanças testáveis em vários módulos | Usar branches isoladas para propostas e revisar o diff e os resultados reais dos testes. O desenvolvimento assistido por agente foi exercitado neste repositório. |

Um bot ou agente de IA pode propor, explicar e testar mudanças. Um mantenedor humano deve aprová-las antes do merge, e o agente deve ficar sem credenciais para aprovar, mesclar ou publicar sua própria proposta. Aplique a mesma política ao Dependabot. Evite aprovação automática e publicação baseada apenas no relatório do agente. Registre a revisão humana no pull request. A aplicação obrigatória dessa política depende das regras que o mantenedor configurar no GitHub.

## Critérios de publicação

Revise o [roadmap](ROADMAP.md) e resolva as pendências de estabilidade. Confira o commit exato da versão com a suíte, a matriz de três distribuições e os testes de serviços em VMs. Use convidados limpos para validar os perfis de pós-instalação e fluxos privilegiados representativos, incluindo backup e recuperação da configuração. Documente particularidades por distribuição nos dois idiomas. Um mantenedor humano revisa as evidências e autoriza a tag estável e a publicação no GitHub.


## Manutenção dos scripts independentes

Edite os módulos originais ou `tools/generate-standalone.mjs`, não as cópias geradas. Com Node.js no ambiente de desenvolvimento, rode `node tools/generate-standalone.mjs` e `node tools/generate-standalone.mjs --check` na raiz. Execute `bash tests/standalone.sh` para conferir sintaxe, ajuda e simulações isoladas. O usuário final não precisa de Node.js ou ferramentas de teste.
