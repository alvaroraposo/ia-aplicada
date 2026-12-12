#!/usr/bin/env bash
# Padroniza o nome das pastas de projeto no formato:
#   exemplo-NN[-resto-do-nome]   (tudo minúsculo, NN com dois dígitos)
#
# Uso:
#   padronizar.sh [--aplicar] [caminho]
#
#   caminho   pasta-base que contém os projetos (padrão: modulo01) OU uma
#             única pasta de projeto (quando o nome dela começa com "exemplo").
#   --aplicar renomeia de fato. Sem essa flag, só mostra o plano (dry-run).
#
# Saída: uma linha por pasta, separada por TAB:
#   STATUS <TAB> caminho-atual <TAB> caminho-novo <TAB> observação
# STATUS: OK | RENOMEAR | RENOMEADA | CONFLITO | IGNORADA

set -euo pipefail

aplicar=0
if [ "${1:-}" = "--aplicar" ]; then
  aplicar=1
  shift
fi

alvo="${1:-modulo01}"
alvo="${alvo%/}"

if [ ! -d "$alvo" ]; then
  echo "ERRO: pasta não encontrada: $alvo" >&2
  exit 2
fi

# Uma única pasta de projeto ou todas as subpastas diretas da pasta-base.
nome_alvo=$(basename -- "$alvo")
if [[ "${nome_alvo,,}" == exemplo* ]]; then
  pastas=("$alvo")
else
  pastas=()
  for p in "$alvo"/*/; do
    [ -d "$p" ] && pastas+=("${p%/}")
  done
fi

# Calcula o nome padronizado. Imprime vazio se o nome não seguir "exemplo + número".
padronizar_nome() {
  local nome="${1,,}"   # tudo minúsculo
  if [[ "$nome" =~ ^exemplo[^a-z0-9]*([0-9]+)(.*)$ ]]; then
    local numero resto
    numero=$(printf '%02d' "$((10#${BASH_REMATCH[1]}))")
    # Troca qualquer sequência de separadores (_, espaço, -, ponto...) por um único "-"
    resto=$(printf '%s' "${BASH_REMATCH[2]}" | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//')
    printf 'exemplo-%s%s' "$numero" "${resto:+-$resto}"
  fi
}

# Renomeia preservando o histórico do git quando a pasta é versionada.
# Usa um nome temporário para funcionar também em sistemas de arquivos que
# não diferenciam maiúsculas de minúsculas (ex.: Exemplo-01 -> exemplo-01).
renomear() {
  local de="$1" para="$2" tmp="$1.__renomeando__$$"
  if git ls-files --error-unmatch -- "$de" >/dev/null 2>&1; then
    git mv -- "$de" "$tmp"
    git mv -- "$tmp" "$para"
  else
    mv -- "$de" "$tmp"
    mv -- "$tmp" "$para"
  fi
}

declare -A destinos=()
for pasta in "${pastas[@]}"; do
  pai=$(dirname -- "$pasta")
  nome=$(basename -- "$pasta")
  novo=$(padronizar_nome "$nome")

  if [ -z "$novo" ]; then
    printf 'IGNORADA\t%s\t-\tnome não começa com "exemplo" seguido de número\n' "$pasta"
    continue
  fi

  destino="$pai/$novo"

  if [ "$nome" = "$novo" ]; then
    printf 'OK\t%s\t%s\tjá está no padrão\n' "$pasta" "$destino"
    destinos["$destino"]=1
    continue
  fi

  # Conflito: o destino já existe (e não é a mesma pasta com outra caixa) ou
  # outra pasta deste lote vai para o mesmo nome.
  if { [ -e "$destino" ] && [ "${nome,,}" != "$novo" ]; } || [ -n "${destinos[$destino]:-}" ]; then
    printf 'CONFLITO\t%s\t%s\to destino já existe ou é usado por outra pasta\n' "$pasta" "$destino"
    continue
  fi
  destinos["$destino"]=1

  if [ "$aplicar" -eq 1 ]; then
    renomear "$pasta" "$destino"
    printf 'RENOMEADA\t%s\t%s\t\n' "$pasta" "$destino"
  else
    printf 'RENOMEAR\t%s\t%s\t\n' "$pasta" "$destino"
  fi
done
