#!/usr/bin/env bash
# Hook PreToolUse (Write|Edit): avisa quando um EXEMPLO.MD vai ser criado ou modificado.
# Roda antes da ferramenta, então "o arquivo já existe?" diz se é criação ou modificação.

arquivo=$(jq -r '.tool_input.file_path // empty')
[ "$(basename -- "$arquivo")" = "EXEMPLO.MD" ] || exit 0

raiz="${CLAUDE_PROJECT_DIR:-$PWD}"
relativo=$(realpath -m --relative-to="$raiz" -- "$arquivo")

if [ -e "$arquivo" ]; then
  msg="MODIFICANDO EXEMPLO.MD para o projeto: $relativo"
else
  msg="CRIANDO EXEMPLO.MD para o projeto: $relativo"
fi

jq -n --arg m "$msg" '{systemMessage: $m}'
