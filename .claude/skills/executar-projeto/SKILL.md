---
name: executar-projeto
description: Executa um projeto de exemplo do curso a partir do caminho relativo da raiz do projeto. Cria o package.json com npm init se ele não existir, instala as dependências com npm install se faltar node_modules ou algum pacote e roda o projeto em segundo plano. Use quando o usuário pedir para executar, rodar ou iniciar um exemplo.
argument-hint: <caminho relativo do projeto, ex.: modulo01/exemplo-00>
allowed-tools: Bash(bash .claude/skills/executar-projeto/preparar.sh:*), Bash(npm run:*), Bash(node:*), Bash(npx --yes http-server:*)
---

Execute o projeto cujo caminho relativo, a partir da raiz do repositório, é:

<caminho>$ARGUMENTS</caminho>

## Passos

1. **Preparar.** A partir da raiz do repositório (`cd "$(git rev-parse --show-toplevel)"`), execute:
   `bash .claude/skills/executar-projeto/preparar.sh <caminho>`
   O script valida o caminho, roda `npm init -y` se não houver `package.json`, roda `npm install` se faltar `node_modules` ou algum pacote declarado e escolhe o comando de execução. A saída tem linhas `CHAVE=valor`:
   - `ERRO=...` (código 2 ou 3): mostre a mensagem e a lista de projetos (ou o log do npm) e pare. Não tente corrigir sozinho.
   - `PASSO=...`: ações executadas; informe-as ao usuário.
   - `COMANDO=...`: o comando para rodar o projeto.
   - `AVISO=...`: pré-requisitos a verificar.

   Se o valor entre as tags `<caminho>` estiver vazio, rode o script sem argumento: ele responde com a lista de projetos.

2. **Conferir pré-requisitos.** Se houver `AVISO`, leia o `README.md` ou o `EXEMPLO.MD` do projeto e o `.claude/CLAUDE.md` para entender o que é necessário (ex.: `npm run docker:infra:up` no exemplo-09, `docker compose up -d` no `exemplo-08-context7/empty`, Ollama local no exemplo-10, flags do Chrome no exemplo-05). Não suba containers nem altere configurações sem perguntar ao usuário.

3. **Sem comando.** Se `COMANDO` vier vazio, o projeto não tem o que executar (ex.: só prompts e `example.mcp.json`). Explique o que o projeto contém, segundo o `.claude/CLAUDE.md`, e pare. Se houver scripts shell (`AVISO=há scripts shell`), mostre-os e pergunte antes de executá-los.

4. **Executar.** Dentro da pasta do projeto, rode o `COMANDO` com `run_in_background: true`, porque a maioria dos exemplos é servidor ou usa `--watch` e não termina sozinha. Exceção: se o comando terminar por conta própria (ex.: um script `node` sem `--watch`), rode em primeiro plano.

5. **Verificar.** Leia a saída do processo em segundo plano assim que houver algo (use Monitor para esperar até aparecer uma URL, "listening", "ready" ou um erro). Informe ao usuário:
   - a URL e a porta (ex.: `http://localhost:3000`) ou o resultado do script;
   - os erros, se houver, com as linhas relevantes do log. Não altere o código do projeto para corrigi-los sem pedir.

6. **Resposta final.** Em poucas linhas: o que foi preparado (`npm init`, `npm install`), o comando executado, onde acessar e como parar o processo (o id da tarefa em segundo plano). Pare apenas processos que você mesmo iniciou.
