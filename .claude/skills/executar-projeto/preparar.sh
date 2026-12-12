#!/usr/bin/env bash
# Prepara um projeto de exemplo para ser executado:
#   1. valida o caminho (relativo à raiz do repositório);
#   2. cria o package.json com "npm init -y" se ele não existir;
#   3. roda "npm install" se faltar node_modules ou algum pacote declarado;
#   4. escolhe o comando de execução.
#
# Uso: preparar.sh <caminho-relativo-do-projeto>
#
# Saída: linhas CHAVE=valor
#   PROJETO=<caminho>        projeto validado
#   PASSO=<descrição>        cada ação executada (npm init, npm install)
#   COMANDO=<comando>        comando para executar o projeto (vazio = nada a executar)
#   AVISO=<texto>            pré-requisitos ou observações
# Códigos de saída: 0 ok | 2 caminho ausente/inválido | 3 falha no npm

set -uo pipefail

raiz=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
cd "$raiz" || exit 2

listar_projetos() {
  echo "Projetos disponíveis:"
  for p in modulo01/*/; do echo "- ${p%/}"; done
}

caminho="${1:-}"
caminho="${caminho%/}"

if [ -z "$caminho" ]; then
  echo "ERRO=Informe o caminho relativo do projeto. Exemplo: modulo01/exemplo-00"
  listar_projetos
  exit 2
fi

# O caminho precisa existir, ser uma pasta e ficar dentro do repositório.
absoluto=$(realpath -m -- "$caminho")
if [ ! -d "$absoluto" ] || [[ "$absoluto" != "$raiz"/* ]]; then
  echo "ERRO=Caminho inválido: $caminho"
  listar_projetos
  exit 2
fi

echo "PROJETO=$caminho"
cd "$absoluto" || exit 2

# --- 1. package.json -------------------------------------------------------
if [ ! -f package.json ]; then
  # Se o package.json estiver numa subpasta (ex.: exemplo-02/DuckHunt-JS),
  # o caminho informado não é a raiz do projeto: não cria um package.json vazio.
  sub=$(find . -mindepth 2 -maxdepth 3 -name package.json -not -path '*/node_modules/*' | sed 's#^\./##; s#/package.json$##' | sort)
  if [ -n "$sub" ]; then
    echo "ERRO=$caminho não tem package.json, mas há projetos em subpastas. Informe um destes caminhos:"
    while IFS= read -r s; do echo "- $caminho/$s"; done <<<"$sub"
    exit 2
  fi
  if npm init -y >/dev/null 2>&1; then
    echo "PASSO=package.json criado com npm init -y"
  else
    echo "ERRO=falha ao executar npm init -y"
    exit 3
  fi
fi

# --- 2. dependências -------------------------------------------------------
# Instala se não houver node_modules (e o projeto declarar pacotes) ou se o
# "npm ls" acusar pacote faltando/inválido.
tem_deps=$(node -e 'const p=require("./package.json");process.stdout.write(String(Object.keys({...p.dependencies,...p.devDependencies}).length>0))')
precisa_instalar=0
if [ "$tem_deps" = "true" ] && [ ! -d node_modules ]; then
  precisa_instalar=1
elif [ "$tem_deps" = "true" ] && ! npm ls --depth=0 >/dev/null 2>&1; then
  precisa_instalar=1
fi

if [ "$precisa_instalar" -eq 1 ]; then
  log=$(mktemp)
  if npm install >"$log" 2>&1; then
    echo "PASSO=dependências instaladas com npm install"
  else
    echo "ERRO=falha no npm install (últimas linhas abaixo)"
    tail -n 20 "$log"
    rm -f "$log"
    exit 3
  fi
  rm -f "$log"
fi

# --- 3. comando de execução ------------------------------------------------
# Prioridade: script "dev" (modo desenvolvimento, não exige build), depois
# "start" e "serve". Sem scripts, deduz pelo arquivo de entrada.
script=$(node -e 'const s=require("./package.json").scripts||{};for(const n of ["dev","start","serve"]){if(s[n]){process.stdout.write(n);break}}')
main=$(node -e 'process.stdout.write(require("./package.json").main||"")')

if [ -n "$script" ]; then
  echo "COMANDO=npm run $script"
elif [ -f index.html ]; then
  echo "COMANDO=npx --yes http-server . -p 8080"
elif [ -n "$main" ] && [ -f "$main" ]; then
  echo "COMANDO=node $main"
elif [ -f index.js ]; then
  echo "COMANDO=node index.js"
else
  echo "COMANDO="
  echo "AVISO=nenhum script dev/start/serve nem arquivo de entrada (index.html, index.js) encontrado"
fi

# --- 4. avisos de pré-requisitos -------------------------------------------
engine=$(node -e 'process.stdout.write((require("./package.json").engines||{}).node||"")')
[ -n "$engine" ] && echo "AVISO=o projeto exige Node $engine (atual: $(node -v))"
ls docker-compose*.y*ml compose*.y*ml infra/docker-compose*.y*ml >/dev/null 2>&1 \
  && echo "AVISO=o projeto tem docker compose: a infraestrutura pode precisar estar no ar antes"
[ -f .env.example ] && [ ! -f .env ] && echo "AVISO=existe .env.example mas não existe .env"
ls *.sh >/dev/null 2>&1 && echo "AVISO=há scripts shell na raiz: $(ls *.sh | tr '\n' ' ')"
exit 0
