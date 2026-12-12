---
name: padronizar-pastas
description: Padroniza (renomeia) as pastas de projeto no formato exemplo-NN[-nome], tudo em minúsculas, com o número em dois dígitos. Mostra o plano, pede confirmação e depois atualiza as referências aos nomes antigos.
argument-hint: "[caminho: pasta-base (padrão modulo01) ou uma pasta de projeto]"
disable-model-invocation: true
allowed-tools: Bash(bash .claude/skills/padronizar-pastas/padronizar.sh:*), Bash(git status:*), Bash(grep:*)
---

Padronize o nome das pastas de projeto do curso.

<caminho>$ARGUMENTS</caminho>

## Regra do nome

- Começa com `exemplo`, seguido de `-` e de um número com **dois dígitos** (`exemplo-00`, `exemplo-07`, `exemplo-11`).
- Se houver outro termo depois do número, ele vem precedido de `-` (`exemplo-01-ecommerce-recomendations`).
- O nome inteiro fica em **minúsculas**. Separadores (`_`, espaço, `.`, `--`) viram um único `-`.

Exemplos: `exemplo00` → `exemplo-00`; `exemplo03-webai01` → `exemplo-03-webai01`; `Exemplo_5_WebAI` → `exemplo-05-webai`.

O cálculo é feito pelo script [padronizar.sh](padronizar.sh). Não calcule os nomes manualmente.

## Passos

1. **Plano (dry-run).** Na raiz do repositório, execute:
   `bash .claude/skills/padronizar-pastas/padronizar.sh <caminho>`
   Se o valor entre as tags `<caminho>` estiver vazio, omita o argumento (o padrão é `modulo01`). A saída tem uma linha por pasta: `STATUS<TAB>atual<TAB>novo<TAB>observação`.

2. **Mostrar o plano** ao usuário numa tabela `Pasta atual | Novo nome | Situação`, agrupando:
   - `RENOMEAR`: será renomeada;
   - `OK`: já está no padrão;
   - `CONFLITO`: não será renomeada (o destino já existe); explique e sugira que o usuário resolva manualmente;
   - `IGNORADA`: o nome não tem `exemplo` + número; não é possível padronizar automaticamente.

   Se não houver nenhuma linha `RENOMEAR`, diga que está tudo no padrão e pare.

3. **Confirmar.** Antes de renomear, pergunte ao usuário (com AskUserQuestion) se pode aplicar as renomeações listadas. Avise que processos rodando dentro dessas pastas (`npm start`, `docker compose`, servidores) devem ser parados antes. Sem confirmação, não renomeie nada.

4. **Aplicar.** Execute o mesmo comando com `--aplicar`:
   `bash .claude/skills/padronizar-pastas/padronizar.sh --aplicar <caminho>`
   O script usa `git mv` nas pastas versionadas (preserva o histórico) e `mv` nas demais. Não renomeie de outra forma.

5. **Atualizar referências.** Para cada pasta renomeada, procure o nome antigo como palavra inteira nos arquivos de texto do repositório, ignorando `node_modules/`, `.git/`, `dist/`, `build/` e lockfiles, por exemplo:
   `grep -rnw --exclude-dir={node_modules,.git,dist,build} --exclude='*lock*' -e '<nome-antigo>' .`
   Isso inclui `README.md`, `.claude/CLAUDE.md`, os `EXEMPLO.MD` e arquivos de configuração. Mostre as ocorrências e troque pelo nome novo apenas onde a referência é ao **caminho da pasta** (não altere textos que por acaso tenham o mesmo termo com outro sentido). Edições em `EXEMPLO.MD` pedem confirmação do usuário.

6. **Resumo final.** Liste as pastas renomeadas, os arquivos cujas referências foram atualizadas, os conflitos/ignoradas que ficaram pendentes e lembre que `git status` mostra as renomeações para revisão. Não faça commit.
