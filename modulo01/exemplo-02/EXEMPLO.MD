# Exemplo 02 – Duck Hunt jogado por uma IA (YOLOv5n + TensorFlow.js em Web Worker)

> Projeto analisado: [`DuckHunt-JS/`](DuckHunt-JS/). Esta pasta (`modulo01/exemplo-02`) contém apenas esse subprojeto.

## 1. O que o projeto faz

O projeto parte do **DuckHunt-JS**, uma versão em JavaScript/HTML5 do clássico *Duck Hunt* do Nintendo, escrita por Matt Surabian (licença MIT, veja [README.md](DuckHunt-JS/README.md) e [LICENSE](DuckHunt-JS/LICENSE)). O curso adicionou a pasta [`machine-learning/`](DuckHunt-JS/machine-learning/). Com ela, **um modelo de visão computacional olha a tela do jogo, encontra os patos e atira neles sozinho**, sem nenhum clique do jogador.

### Fluxo de ponta a ponta

```
DOMContentLoaded
   │
   ▼
main.js ──► new Game() ──► game.load()   (PixiJS cria o canvas, carrega sprites, inicia a fase)
   │
   ▼
machine-learning/main.js: main(game)
   ├─ buildLayout()        → HUD extra com "Score" e "Predictions" (canto superior direito)
   ├─ new Worker(worker.js) → thread separada que carrega o YOLOv5n
   └─ setInterval(200 ms):
         canvas = renderer.extract.canvas(game.stage)   ("print" da cena)
         bitmap = createImageBitmap(canvas)
         worker.postMessage({ type: "predict", image: bitmap }, [bitmap])
                                   │
                                   ▼  (Web Worker)
         preprocessImage → tensor [1, 640, 640, 3] normalizado em [0, 1]
         runInference    → caixas, pontuações e classes
         processPrediction → só "kite" com score ≥ 0.4 → centro da caixa
         postMessage({ type: "prediction", x, y, score })
                                   │
                                   ▼  (thread principal)
         worker.onmessage → atualiza o HUD, move a mira (Aim) e chama
         game.handleClick({ global }) → o tiro é processado como um clique real
```

Em resumo: **a thread principal só desenha o jogo e captura imagens; toda a inferência acontece no worker**. Quando o worker detecta um pato, devolve o ponto central dele, e o jogo "clica" nesse ponto.

### Como executar

1. `cd modulo01/exemplo-02/DuckHunt-JS`
2. `npm install`
3. `npm start`: sobe o `webpack-dev-server` em `http://localhost:8080` e abre o navegador automaticamente (`open: true`).

**Atenção: falta a pasta `dist/` nesta cópia.** O `webpack-dev-server` serve arquivos estáticos de `dist/` ([webpack.config.js](DuckHunt-JS/webpack.config.js)), e o código depende de arquivos que ficam nela:

- `dist/index.html`: a página que carrega o bundle `duckhunt.js` (não existe nenhum `index.html` no projeto);
- `dist/sprites.json` e `dist/sprites.png`: a spritesheet carregada em `new Game({ spritesheet: 'sprites.json' })`;
- `dist/audio.json` e os arquivos de áudio: [Sound.js](DuckHunt-JS/src/modules/Sound.js) faz `import audioSpriteSheet from '../../dist/audio.json'`, então **o próprio build falha** sem esse arquivo.

O README original diz que o repositório "ships with committed dist files", mas o [`modulo01/.gitignore`](../.gitignore) ignora `dist/`, então esses arquivos não foram versionados aqui. Para rodar, há duas opções: copiar a pasta `dist/` do repositório original (`https://github.com/MattSurabian/DuckHunt-JS`) ou gerá-la com `npm run images` (exige o TexturePacker) e `npm run audio` (exige o ffmpeg). Mesmo gerando os assets, o `index.html` precisa vir do repositório original ou ser escrito à mão.

O navegador também precisa de acesso à internet, porque o worker baixa o TensorFlow.js de uma CDN (veja a seção 3).

## 2. Arquitetura e por que foi escolhida

### 2.1 Organização geral

| Camada | Onde | Papel |
|---|---|---|
| Jogo (código de terceiros) | [`src/`](DuckHunt-JS/src/) | Classes ES6 orientadas a objetos: `Game` (regras e estado), `Stage` (cena), `Duck`, `Dog` e `Aim` (personagens), `Hud` (textos e contadores) e `Sound` (áudio) |
| Integração com IA | [`machine-learning/main.js`](DuckHunt-JS/machine-learning/main.js) | "Cola" entre o jogo e o worker: captura frames, recebe as predições e dispara tiros |
| Inferência | [`machine-learning/worker.js`](DuckHunt-JS/machine-learning/worker.js) | Web Worker com TensorFlow.js e o modelo YOLOv5n |
| HUD da IA | [`machine-learning/layout.js`](DuckHunt-JS/machine-learning/layout.js) | Mostra o score da predição e as coordenadas |
| Modelo | [`machine-learning/yolov5n_web_model/`](DuckHunt-JS/machine-learning/yolov5n_web_model/) | Grafo TF.js (`model.json`), pesos (`*.bin`) e nomes das classes (`labels.json`) |
| Build | [`webpack.config.js`](DuckHunt-JS/webpack.config.js) | Empacota tudo em `dist/duckhunt.js`, transpila com Babel e copia o modelo para `dist/` |

Não é MVC. O jogo segue um padrão de **objetos de jogo + loop de animação** (o `ticker` do PixiJS chama `shouldWaveEnd()` a cada frame), e a IA foi acoplada como um **produtor/consumidor assíncrono**: a thread principal produz imagens e o worker produz coordenadas.

### 2.2 Decisões e motivos

| Decisão | Motivo |
|---|---|
| **Web Worker para a inferência** | Rodar a rede neural na thread principal travaria a animação. Os comentários em `machine-learning/main.js` dizem isso: "Thread principal nunca processa nada. Thread secundária termina e atualiza a tela, disparando evento". |
| **Captura a cada 200 ms** | Equivale a cerca de 5 inferências por segundo. Provavelmente é um equilíbrio entre reagir rápido (os patos se movem em 0,5 s a 3 s por trecho) e não enfileirar mais imagens do que o worker consegue processar. O comentário do worker sugere ajustar isso ("Controlar quantas imagens mandamos para análise"). |
| **`ImageBitmap` + lista de transferência `[bitmap]`** | O segundo argumento de `postMessage` **transfere** a posse do bitmap para o worker sem copiar os pixels, o que é bem mais barato que clonar a imagem a cada 200 ms. |
| **Disparar o tiro via `game.handleClick`** | Reaproveita toda a regra do jogo (munição, som, pontuação, acerto por raio), como se o jogador tivesse clicado. A IA não precisa conhecer as regras. |
| **Modelo pré-treinado (YOLOv5n), sem treino** | Não existe dataset de patos do Duck Hunt. O projeto usa um detector genérico treinado no COCO e filtra uma classe que "parece" o pato. |
| **Filtro pela classe `"kite"` (pipa)** | O COCO não tem a classe "pato". O comentário do código diz apenas "Filtra apenas a classe desejada (exemplo: 'kite')". **Inferência:** provavelmente o autor testou e viu que os sprites pixelados dos patos voando eram classificados como "kite" com mais frequência que como "bird". |
| **Generator (`function*`) em `processPrediction`** | Os comentários explicam: o modelo pode encontrar vários patos, e o gerador entrega um por vez "para não acumular dados em memória e não perder o timing do disparo". |
| **`tf.tidy` e `dispose`** | O TF.js aloca tensores na GPU (WebGL), e o coletor de lixo do JavaScript não os libera. Sem isso, a memória vazaria a cada 200 ms. |
| **Warm-up com `tf.ones`** | A primeira execução de um grafo no WebGL compila os shaders e é lenta. Rodar uma inferência "falsa" no carregamento evita travar o primeiro tiro. |
| **`CopyWebpackPlugin` copiando o modelo para `dist/`** | O worker baixa `yolov5n_web_model/model.json` por `fetch` em tempo de execução. O arquivo precisa estar servido ao lado do bundle, não dentro dele. |
| **TF.js via `importScripts` de CDN** | Não exige instalar o `@tensorflow/tfjs` como dependência. **Inferência:** foi a forma mais simples de ter o objeto global `tf` dentro do worker. |

### 2.3 O modelo de ML: YOLOv5n

**YOLO** significa *You Only Look Once*: um detector de objetos que, em **uma única passada** pela rede, prevê ao mesmo tempo onde estão os objetos (caixas) e o que eles são (classes). O "**v5**" é a versão da família (Ultralytics), e o "**n**" é *nano*, a menor variante, pensada para dispositivos fracos e para o navegador.

O projeto **não treina** nada: ele só carrega um grafo já convertido. As informações abaixo vêm da leitura do [`model.json`](DuckHunt-JS/machine-learning/yolov5n_web_model/model.json):

| Item | Valor no arquivo | Explicação |
|---|---|---|
| Formato | `"format": "graph-model"` | Grafo congelado (*frozen graph*) do TensorFlow, carregado com `tf.loadGraphModel`. Não é treinável no navegador. |
| Conversor | `TensorFlow.js Converter v4.5.0` (gerado com TF 2.12.0) | O modelo PyTorch original foi exportado para TensorFlow e depois convertido para TF.js. |
| Entrada | placeholder `x`, forma `[1, 640, 640, 3]`, `float32` | 1 imagem (lote/*batch* de 1), 640×640 pixels, 3 canais RGB (*Red, Green, Blue*), no layout NHWC (*batch, height, width, channels*). |
| Pesos | 2 shards, 7.537.976 bytes no total | Em `float32` (4 bytes cada), são cerca de **1,9 milhão de parâmetros**, o tamanho típico do YOLOv5n. |
| Classes | 80 rótulos em [`labels.json`](DuckHunt-JS/machine-learning/yolov5n_web_model/labels.json) | As classes do dataset **COCO** (*Common Objects in Context*). "kite" é o índice 33. |
| Saídas | `Identity`, `Identity_1`, `Identity_2` (float) e `Identity_3` (int32) | Caixas, pontuações, classes e número de detecções válidas. O código usa só as 3 primeiras. |
| Pós-processamento embutido | nó `agnostic_nms` com `NonMaxSuppressionV3` | O NMS já roda dentro do grafo (veja abaixo). |

**Camadas e operações encontradas no grafo** (638 nós):

- `_FusedConv2D`: convoluções 2D com *bias* e normalização de lote (*batch normalization*) "fundidas" em uma só operação pelo conversor, o que deixa a inferência mais rápida. A convolução é a operação básica de visão: um filtro pequeno desliza pela imagem e detecta padrões (bordas, texturas, formas).
- `Sigmoid` + `Mul`: juntas formam a ativação **SiLU** (*Sigmoid Linear Unit*), `x · sigmoid(x)`, usada pelo YOLOv5 em todas as camadas. É suave e não "mata" valores negativos de uma vez como a ReLU (*Rectified Linear Unit*), o que costuma treinar melhor redes profundas. O `Sigmoid` também aparece na cabeça de detecção, para transformar as saídas em probabilidades entre 0 e 1.
- `MaxPool`: compõe o bloco **SPPF** (*Spatial Pyramid Pooling – Fast*), que junta informações de regiões de vários tamanhos para detectar objetos grandes e pequenos.
- `ResizeNearestNeighbor` + `ConcatV2`: o *upsampling* e a concatenação do "pescoço" (*neck*) **PANet** (*Path Aggregation Network*), que mistura mapas de características de resoluções diferentes.
- `NonMaxSuppressionV3` dentro de um laço `while`: o **NMS** (*Non-Maximum Suppression*). Ele remove caixas duplicadas que apontam para o mesmo objeto. Como o nome do nó é `agnostic_nms`, a supressão ignora a classe.

De forma conceitual, a arquitetura do YOLOv5 é *backbone* CSP-Darknet (CSP = *Cross Stage Partial*) → *neck* SPPF + PANet → *head* que prevê caixas em 3 escalas. Isso vem do conhecimento geral sobre o YOLOv5, já que os nomes das camadas no grafo convertido são genéricos.

**Parâmetros do NMS gravados nos pesos** (lidos dos arquivos `.bin`):

| Constante | Valor | Significado |
|---|---|---|
| `max_output_size` | 100 | No máximo 100 detecções por imagem. Por isso as saídas têm 100 posições, e as não usadas vêm com score 0. |
| `iou_threshold` | 0,45 | Duas caixas com **IoU** (*Intersection over Union*, a área de interseção dividida pela área de união) acima de 45% são consideradas o mesmo objeto, e só a de maior score fica. É o valor padrão do YOLOv5. |
| `score_threshold` | 0,25 | Caixas com confiança abaixo de 25% são descartadas já dentro do modelo. O código ainda aplica um filtro mais rígido, de 0,4. |

**Loss e otimizador:** não se aplicam a este projeto, que só faz inferência. Para referência, o YOLOv5 original é treinado com uma loss composta de CIoU (*Complete IoU*) para as caixas e BCE (*Binary Cross-Entropy*) para a confiança e as classes, e usa o otimizador SGD (*Stochastic Gradient Descent*). Nada disso aparece no código daqui.

## 3. Pacotes utilizados

Versões resolvidas no [`package-lock.json`](DuckHunt-JS/package-lock.json) (`lockfileVersion` 3). Quase tudo está em `devDependencies`, porque o resultado final é um bundle estático.

### 3.1 Usados em tempo de execução (entram no bundle)

| Pacote | Versão | Para que serve | O que o projeto usa |
|---|---|---|---|
| `pixi.js` | 8.11.0 | Motor de renderização 2D (WebGL/Canvas) | `Application`, `Assets.load`, `Container`, `Sprite`, `AnimatedSprite`, `Graphics`, `Text`, `Point`; `app.renderer.extract.canvas()` (captura de tela para a IA), `app.ticker`, `getGlobalPosition()` |
| `gsap` (GreenSock) | 1.20.6 | Animações por interpolação (*tweens*) e linhas do tempo | `TimelineLite` (em `Character`), `TweenMax.to` (em `Dog`), `timeline.to/add/pause/play/getChildren/isActive` |
| `howler` | 2.1.3 | Áudio (Web Audio API com *fallback* para HTML5 Audio) | `Howl` com sprite de áudio; `play`, `stop`, `pause`, `mute`, `on('play'/'stop'/'end')` |
| `lodash` | 4.17.21 | Utilitários | `remove`, `some`, `find`, `delay`, `inRange`, `random`, `assign` (como `_extend`), `noop` |
| `bluebird` | 3.7.2 | Biblioteca de Promises | `BPromise` e `BPromise.all` em `Stage` (`preLevelAnimation`, `flyAway`) |
| **TensorFlow.js** (`@tensorflow/tfjs`) | `@latest` da CDN jsDelivr (**não fixada**) | ML no navegador | `tf.ready`, `tf.loadGraphModel`, `model.executeAsync`, `model.inputs[0].shape`, `tf.ones`, `tf.tidy`, `tf.dispose`, `tf.browser.fromPixels`, `tf.image.resizeBilinear`, `.div`, `.expandDims`, `tensor.data()` |

O TensorFlow.js **não está no `package.json`**: ele é carregado com `importScripts("https://cdn.jsdelivr.net/npm/@tensorflow/tfjs@latest")`. Como a versão é `@latest`, uma atualização futura da biblioteca pode mudar o comportamento sem nenhuma alteração no projeto.

### 3.2 Build, servidor e qualidade

| Pacote | Versão | Para que serve | Uso no projeto |
|---|---|---|---|
| `webpack` | 5.101.0 | Empacotador | Gera `dist/duckhunt.js` e o chunk do worker (detecta `new Worker(new URL(...))`) |
| `webpack-cli` | 6.0.1 | CLI do webpack | Script `build` |
| `webpack-dev-server` | 5.2.2 | Servidor de desenvolvimento com *live reload* | Script `start` |
| `babel-loader` | 10.0.0 | Integra o Babel ao webpack | Regra `test: /\.js$/` |
| `@babel/preset-env` | 7.28.0 | Transpila ES moderno conforme os navegadores-alvo | `presets: ['@babel/preset-env']` |
| `@babel/core` | 7.28.0 (transitiva) | Núcleo do Babel, exigido pelo `babel-loader` | Indireto |
| `copy-webpack-plugin` | 13.0.0 | Copia arquivos para a saída | Copia `machine-learning/yolov5n_web_model` → `dist/yolov5n_web_model` |
| `eslint` | 4.19.1 | Linter | Script `lint` |
| `eslint-plugin-import` | 2.20.2 | Regras de import/export | `plugin:import/errors` e `plugin:import/warnings` |
| `gulp` | 4.0.2 | Executor de tarefas | Tarefas `audio`, `images`, `deploy` e `default` |
| `gulp-shell` | 0.8.0 | Roda comandos de shell no gulp | Chama `TexturePacker` e `aws s3 sync` |
| `gulp-connect` | 5.7.0 | Servidor com *live reload* para o gulp | `connect.reload()` na tarefa `images` |
| `glob` | 7.1.6 | Busca arquivos por padrão | `glob.sync('./src/assets/sounds/*.mp3')` |
| `audiosprite` | 0.6.0 | Junta vários áudios em um só "sprite" | Declarado, mas o gulp usa a **cópia corrigida** em [`vendor/audiosprite.js`](DuckHunt-JS/vendor/audiosprite.js) |
| `async` | 0.9.2 (transitiva) | Controle de fluxo assíncrono | Usado por `vendor/audiosprite.js` |
| `underscore` | 1.8.3 (transitiva) | Utilitários | Usado por `vendor/audiosprite.js` |

### 3.3 Declarados mas sem uso no código atual

São restos das versões antigas do jogo (webpack 1/2, Babel 6, PixiJS 7): `@pixi/graphics`, `@pixi/sprite-animated` e `@pixi/text` (7.4.3, que conflitam em versão com o `pixi.js` 8), `babel-core` 6.26.3, `babel-preset-es2015` 6.24.1, `exports-loader`, `file-loader`, `json-loader`, `script-loader`, `hard-source-webpack-plugin`, `node-object-hash` e `tween.js`. Nenhum arquivo do projeto os importa nem os referencia na configuração do webpack.

## 4. Scripts e configuração

### 4.1 [`package.json`](DuckHunt-JS/package.json)

| Script | Comando | O que faz |
|---|---|---|
| `start` | `webpack-dev-server` | Compila em memória e serve em `http://localhost:8080` com recarga automática. As opções vêm do bloco `devServer` do `webpack.config.js`. |
| `build` | `webpack` | Gera `dist/duckhunt.js`, o chunk do worker, o *source map* e a cópia do modelo. Como `mode` é `development`, o código não é minificado. |
| `lint` | `eslint src/**/*.js` | Verifica o estilo **apenas de `src/`**. A pasta `machine-learning/` e o `main.js` da raiz não passam pelo lint (o worker usa `console.log` e aspas duplas, que as regras proibiriam). |
| `gulp` | `gulp` | Atalho para rodar qualquer tarefa do gulp (`npm run gulp -- deploy`). Sem argumento, executa `default` (`images` + `audio`). |
| `audio` | `gulp audio` | Gera `dist/audio.json` e os arquivos `dist/audio.ogg`/`.mp3`. Exige o **ffmpeg** instalado. |
| `images` | `gulp images` | Gera `dist/sprites.json` e `dist/sprites.png` com o **TexturePacker**. |
| `test` | `echo "Error: no test specified" && exit 1` | Placeholder do npm: não há testes. |

`"engines": { "node": "> 20.0.0" }` documenta que o projeto espera Node maior que 20. O npm só emite um aviso se a versão não bater.

### 4.2 [`webpack.config.js`](DuckHunt-JS/webpack.config.js)

| Opção | Valor | Explicação |
|---|---|---|
| `mode` | `'development'` | Build sem minificação e com nomes legíveis. |
| `context` | `__dirname` | Caminhos relativos partem da raiz do projeto. |
| `entry.duckhunt` | `'./main.js'` | Ponto de entrada. A chave `duckhunt` vira o nome do arquivo de saída. |
| `output.path` / `filename` | `dist/`, `'[name].js'` | Gera `dist/duckhunt.js`. |
| `devtool` | `'source-map'` | Arquivo `.map` separado, para depurar o código original no DevTools. |
| `module.rules[0]` | `/\.js$/` com `babel-loader`, excluindo `node_modules` | Transpila o código do projeto. `cacheDirectory: true` guarda o resultado do Babel em disco para acelerar as próximas builds. |
| `module.rules[1..2]` | `.png`, `.mp3`/`.ogg` → `type: 'asset/resource'` | Recurso nativo do webpack 5 que emite o arquivo e devolve a URL (substitui o antigo `file-loader`). |
| `resolve.fallback.path` | `false` | O webpack 5 não inclui mais *polyfills* de módulos do Node. Isso diz "se alguém importar `path`, use um módulo vazio". **Inferência:** necessário por alguma dependência antiga que referencia `path`. |
| `resolve.modules` | `['node_modules']` | Onde procurar pacotes. |
| `resolve.extensions` | `['.js', '.min.js']` | Permite importar sem extensão. Inclui `.min.js` por herança da configuração antiga. |
| `devServer.static.directory` | `dist/` | Serve `index.html`, `sprites.*` e `audio.*` dessa pasta. |
| `devServer.port` | `8080` | Porta padrão citada no README. |
| `devServer.open` | `true` | Abre o navegador ao iniciar. |
| `cache.type` | `'filesystem'` | Cache persistente do webpack em `node_modules/.cache`, para rebuilds mais rápidos. |
| `CopyWebpackPlugin` | `from: machine-learning/yolov5n_web_model`, `to: 'yolov5n_web_model'` | Deixa o modelo acessível em `/yolov5n_web_model/...` em tempo de execução (o comentário diz "this will be accessible at runtime"). |

Sobre o worker: o webpack 5 reconhece `new Worker(new URL("./worker.js", import.meta.url), { type: "module" })` e cria um chunk separado. **Inferência:** como `output.module` não está ativado, o webpack gera um worker clássico, e é por isso que o `importScripts` funciona (ele não existe em *module workers* de verdade).

### 4.3 [`gulpfile.js`](DuckHunt-JS/gulpfile.js)

| Tarefa | Detalhes e parâmetros |
|---|---|
| `audio` | Junta todos os `src/assets/sounds/*.mp3` com o `vendor/audiosprite`. Opções: `output: './dist/audio'` (prefixo dos arquivos gerados), `path: './'` (prefixo das URLs no JSON), `format: 'howler2'` (JSON no formato do Howler 2), `export: 'ogg,mp3'` (dois formatos, para compatibilidade entre navegadores) e `loop: ['quacking', 'sniff']` (sons que tocam em loop). Grava o resultado em `./dist/audio.json`. |
| `images` | Primeiro roda `TexturePacker --version` (o comentário explica que isso serve para falhar cedo se a ferramenta não estiver instalada). Depois roda `TexturePacker --disable-rotation --data dist/sprites.json --format json --sheet dist/sprites.png src/assets/images`. As flags: `--disable-rotation` não gira sprites para economizar espaço (o PixiJS teria que desfazer a rotação); `--data` é o JSON com as coordenadas de cada frame; `--format json` é o formato lido pelo `Assets.load` do PixiJS; `--sheet` é a imagem única gerada. |
| `deploy` | `aws --profile duckhunt s3 sync dist/ s3://duckhuntjs.com --include '*' --acl 'public-read'`: publica `dist/` no bucket S3 (*Simple Storage Service*) do autor original, com ACL (*Access Control List*) de leitura pública. Não é usado no curso. |
| `default` | Roda `images` e `audio` em paralelo (`gulp.parallel`). |

### 4.4 ESLint: [`.eslintrc`](DuckHunt-JS/.eslintrc) e [`eslint/`](DuckHunt-JS/eslint/)

- `.eslintrc` estende os dois arquivos abaixo e define `env.browser: true` (globais como `window` e `document`).
- [`eslint-defaults.json`](DuckHunt-JS/eslint/eslint-defaults.json): `eslint:recommended` + plugin `import`, com estas regras: vírgula final só em multilinha; indentação de 2 espaços (`SwitchCase: 1`); espaço em volta de palavras-chave; `max-len` de 120 colunas como aviso (ignorando comentários); `no-console` como erro; sem espaços no fim da linha; aspas simples; ponto e vírgula obrigatório; nenhum espaço antes do `(` das funções.
- [`eslint-babel.json`](DuckHunt-JS/eslint/eslint-babel.json): `es6`, `sourceType: module` e boas práticas ES6 (`no-var`, `prefer-const`, `object-shorthand`, parênteses em arrow functions etc.). Nesses arquivos, `2` significa erro e `1`, aviso.

### 4.5 Outros arquivos de configuração

- [`.gitignore`](DuckHunt-JS/.gitignore): ignora `node_modules*`, `.terraform` e `*.js.map`.
- [`infrastructure.tf`](DuckHunt-JS/infrastructure.tf): infraestrutura do site original em Terraform. Cria dois buckets S3 na região `us-east-1` (`www.duckhuntjs.com` redireciona para `duckhuntjs.com`, que é o site, com `index.html` também como página de erro) e dois registros DNS **CNAME** (*Canonical Name*) na Cloudflare, com **TTL** (*Time To Live*) de `3600` segundos (1 hora de cache de DNS).
- [`s3policy.json`](DuckHunt-JS/s3policy.json): política do bucket que permite `s3:GetObject` a qualquer um (`"Principal": "*"`) no **ARN** (*Amazon Resource Name*) `arn:aws:s3:::duckhuntjs.com/*`. `"Version": "2012-10-17"` é a versão fixa da linguagem de políticas da AWS (*Amazon Web Services*), não uma data escolhida pelo autor.
- `terraform.tfstate` e `terraform.tfstate.backup`: estado do Terraform, sem recursos registrados. Não têm relação com a IA.

## 5. Estrutura de pastas e arquivos

```
exemplo-02/
├── EXEMPLO.MD                      ← este documento
└── DuckHunt-JS/
    ├── main.js                     ← ponto de entrada: cria o Game e liga a IA
    ├── package.json / package-lock.json
    ├── webpack.config.js           ← build, dev-server, cópia do modelo
    ├── gulpfile.js                 ← geração de sprites/áudio e deploy
    ├── .eslintrc, eslint/          ← regras de lint
    ├── infrastructure.tf, s3policy.json, terraform.tfstate* ← deploy AWS do autor original
    ├── README.md, LICENSE
    ├── vendor/
    │   └── audiosprite.js          ← fork do audiosprite compatível com o Howler 2
    ├── machine-learning/           ← ★ parte adicionada pelo curso
    │   ├── main.js                 ← captura frames, cria o worker, transforma predições em tiros
    │   ├── worker.js               ← TF.js + YOLOv5n: pré-processa, infere, filtra
    │   ├── layout.js               ← HUD "Score / Predictions"
    │   └── yolov5n_web_model/
    │       ├── model.json          ← topologia do grafo + manifesto dos pesos
    │       ├── group1-shard1of2.bin, group1-shard2of2.bin ← pesos (binários)
    │       └── labels.json         ← 80 classes do COCO
    └── src/                        ← jogo original
        ├── data/levels.json        ← configuração das 6 fases
        ├── libs/
        │   ├── levelCreator.js     ← lê uma fase personalizada da query string
        │   └── utils.js            ← distância, direção de voo, tela cheia
        ├── modules/
        │   ├── Game.js             ← estado e regras (ondas, munição, pontuação, vitória)
        │   ├── Stage.js            ← cena 800×600, patos, cachorro, acerto do tiro
        │   ├── Character.js        ← base animada (AnimatedSprite + timeline GSAP)
        │   ├── Duck.js             ← voo aleatório, morte
        │   ├── Dog.js              ← farejar, pegar pato, rir
        │   ├── Aim.js              ← sprite da mira (usado pela IA)
        │   ├── Hud.js              ← textos e contadores com getters/setters dinâmicos
        │   └── Sound.js            ← instância única do Howl
        └── assets/                 ← PNGs e MP3s de origem (entrada do TexturePacker/ffmpeg)
            ├── images/{aim,dog,duck,hud,scene}/
            └── sounds/*.mp3
```

A pasta `dist/` (saída do build e dos assets) **não existe nesta cópia**, como explicado na seção 1.

## 6. Funções, em ordem de relevância

### 6.1 [`machine-learning/worker.js`](DuckHunt-JS/machine-learning/worker.js): o "cérebro"

**Constantes**

| Constante | Valor | Motivo |
|---|---|---|
| `MODEL_PATH` | `` `yolov5n_web_model/model.json` `` | Caminho relativo ao worker. O `CopyWebpackPlugin` coloca o modelo exatamente aí. |
| `LABELS_PATH` | `` `yolov5n_web_model/labels.json` `` | Lista das 80 classes. O índice devolvido pelo modelo vira um nome. |
| `INPUT_MODEL_DIMENTIONS` | `640` | Tamanho de entrada com que o YOLOv5 foi exportado (forma `[1, 640, 640, 3]` no `model.json`). Precisa ser igual, senão o grafo falha. |
| `CLASS_THRESHOLD` | `0.4` | Confiança mínima (40%) para atirar. É mais rígido que o `score_threshold` de 0,25 do NMS interno, para evitar tiros em falsos positivos (nuvens, árvore). O comentário do topo sugere testar valores maiores. |

**`self.onmessage = async ({ data }) => {...}`**: o laço principal do worker.
- Parâmetro: a mensagem `{ type: "predict", image: ImageBitmap }`.
- Ignora mensagens de outro tipo e também as que chegam **antes de o modelo carregar** (`if (!_model) return`).
- Executa `preprocessImage` → `runInference` → `processPrediction` e envia um `postMessage({ type: "prediction", x, y, score })` **para cada** pato encontrado.
- Retorno: nenhum. A comunicação é toda por mensagens.

**`runInference(tensor)`**: executa o modelo.
- Parâmetro: tensor `[1, 640, 640, 3]`.
- Usa `executeAsync` (e não `predict`) porque o grafo tem controle de fluxo dinâmico (o laço `while` do NMS), que só roda no modo assíncrono.
- Libera o tensor de entrada, pega as 3 primeiras saídas (`boxes`, `scores`, `classes`), baixa os dados da GPU com `.data()` em paralelo (`Promise.all`) e libera todas as saídas.
- Retorno: `{ boxes, scores, classes }` como `TypedArray`s. `boxes` tem 4 números por detecção: `[x1, y1, x2, y2]` normalizados entre 0 e 1.
- O comentário "Assume que as 3 primeiras saídas são caixas, pontuações e classes" confirma que essa ordem é uma suposição sobre o export. A 4ª saída (número de detecções válidas) é ignorada.

**`*processPrediction({ boxes, scores, classes }, width, height)`**: função geradora que transforma a saída bruta em alvos.
- Parâmetros: o resultado de `runInference` e a largura e altura da imagem original capturada.
- Para cada índice: pula se `score < CLASS_THRESHOLD`, pula se o rótulo não for `"kite"`, lê a caixa `boxes.slice(index * 4, (index + 1) * 4)`, multiplica as coordenadas normalizadas por `width`/`height` para voltar a pixels e calcula o centro `(x1 + largura/2, y1 + altura/2)`, porque é no centro que o tiro tem mais chance de acertar.
- *Yield*: `{ x, y, score }`, com `score` em porcentagem e 2 casas decimais (`(scores[index] * 100).toFixed(2)`, uma string).
- O laço percorre as 100 posições fixas da saída. As posições vazias têm score 0 e caem no filtro.
- O comentário "o jogo é 640 x 640" não bate com o jogo: a lógica do jogo usa um sistema de 800×600 (`MAX_X`/`MAX_Y` em `Stage.js`), e 640×640 é só o tamanho da entrada do modelo. Como as caixas são normalizadas, multiplicar pelo tamanho da imagem capturada já devolve as coordenadas no espaço dessa imagem.

**`preprocessImage(input)`**: converte a imagem em tensor.
- Parâmetro: `ImageBitmap`.
- `tf.browser.fromPixels` gera um tensor `[H, W, 3]` com inteiros de 0 a 255. `resizeBilinear` redimensiona para `[640, 640]` com interpolação bilinear (média ponderada dos 4 pixels vizinhos, mais suave que "vizinho mais próximo"). `.div(255)` normaliza para `[0, 1]`, a escala usada no treino do YOLOv5. `.expandDims(0)` adiciona a dimensão de lote: `[1, 640, 640, 3]`.
- Tudo dentro de `tf.tidy`, que descarta os tensores intermediários automaticamente.
- Retorno: o tensor final.
- O redimensionamento **não preserva a proporção** (a imagem é esticada). O YOLOv5 original usa *letterbox* (bordas), mas aqui a escolha foi a mais simples. Ela funciona porque as coordenadas são normalizadas e depois reescaladas pelo mesmo fator.

**`loadModelAndLabels()`**: chamada uma vez, no carregamento do worker.
- Espera o backend do TF.js ficar pronto (`tf.ready`, normalmente WebGL), baixa os rótulos e o modelo e faz o *warm-up* com `tf.ones(_model.inputs[0].shape)`, um tensor de 1s com a forma de entrada `[1, 640, 640, 3]`.
- Envia `{ type: "model-loaded" }`. A thread principal **não trata** essa mensagem hoje, porque o `onmessage` de `main.js` só reage a `"prediction"`.
- Sem parâmetros. O retorno é uma Promise sem valor.

O `console.log("🧠 YOLOv5n Web Worker initialized")` no fim do arquivo só registra que o worker subiu.

### 6.2 [`machine-learning/main.js`](DuckHunt-JS/machine-learning/main.js): a ponte entre jogo e IA

**`main(game)`** (export default, assíncrona)
- Parâmetro: a instância de `Game`, já carregada.
- Passos:
  1. `buildLayout(game.app)` cria o HUD da IA.
  2. Cria o worker como `new Worker(new URL("./worker.js", import.meta.url), { type: "module" })`. O `import.meta.url` faz o webpack resolver e empacotar o arquivo.
  3. Esconde a mira (`game.stage.aim.visible = false`) até a primeira predição.
  4. `worker.onmessage`: ao receber `"prediction"`, atualiza o HUD, mostra e posiciona a mira em `(x, y)` (coordenadas locais do `Stage`), converte para coordenadas de tela com `getGlobalPosition()` e chama `game.handleClick({ global: position })`. Isso imita o objeto de evento do PixiJS, que tem a propriedade `global`.
  5. `setInterval(..., 200)` captura a cena com `game.app.renderer.extract.canvas(game.stage)`, converte para `ImageBitmap` e envia ao worker transferindo o bitmap.
- Retorno: o objeto `{ updateHUD }` do layout.
- Valor hardcoded `200` (ms): intervalo de captura, cerca de 5 FPS (*frames per second*) de análise. Veja o motivo provável na seção 2.2.

Pontos de atenção (inferências a partir do código):
- **Cada predição dispara um tiro.** Com 5 capturas por segundo e vários patos detectados por captura, a munição de uma onda (3 ou 4 balas nas primeiras fases) pode acabar em menos de um segundo. Isso explica o comentário do worker sobre aumentar o limiar e controlar quantas imagens são enviadas.
- **As mensagens não esperam o worker terminar.** Se uma inferência levar mais de 200 ms, as mensagens se acumulam na fila do worker, e as predições chegam atrasadas em relação à posição real do pato.
- O acerto depende de a imagem extraída estar no mesmo sistema de coordenadas do `Stage` (800×600 escalado). A posição é aplicada como coordenada local da mira e depois escalada por `getGlobalPosition()`. Se o PixiJS extrair a imagem já no tamanho da janela, a mira fica deslocada quando a janela não tiver 800×600. Não foi possível confirmar isso sem executar o projeto.

### 6.3 [`main.js`](DuckHunt-JS/main.js): ponto de entrada

**Handler de `DOMContentLoaded`** (anônimo, assíncrono): cria `new Game({ spritesheet: 'sprites.json' })`, espera `game.load()` (canvas e texturas prontos, fase iniciada) e só então chama `main(game)`. Essa ordem é necessária porque a IA precisa de `game.app` e de `game.stage.aim`. O terceiro argumento, `false`, é o `useCapture` padrão do `addEventListener`.

### 6.4 [`src/modules/Game.js`](DuckHunt-JS/src/modules/Game.js): regras do jogo

**Constantes:** `BLUE_SKY_COLOR = 0x64b0ff` (céu azul normal), `PINK_SKY_COLOR = 0xfbb4d4` (céu rosa quando os patos fogem, como no jogo original), `SUCCESS_RATIO = 0.6` (é preciso acertar **mais de 60%** dos patos da fase para passar) e `BOTTOM_LINK_STYLE` (fonte Arial de 15px branca para os links do rodapé).

Funções de regra de negócio, da mais relevante para a menos:

| Método | O que faz | Parâmetros e retorno |
|---|---|---|
| `handleClick(event)` | **Ponto onde a IA entra.** Lê `event.global` e verifica, em ordem, os cliques em pausa, mudo, tela cheia e level creator. Se não houver botão de replay, ainda houver munição, a onda não estiver terminando e o jogo não estiver pausado: toca `gunSound`, gasta 1 bala e soma os acertos de `stage.shotsFired(clickPoint, level.radius)`. Se houver botão de replay e ele for clicado, recarrega a página. | `event` com `{ global: {x, y} }`. Sem retorno. |
| `updateScore(ducksShot)` | Soma os acertos e os pontos (`ducksShot * pointsPerDuck`). | Número de patos atingidos. |
| `startLevel()` | Carrega a fase (da URL, se houver `?`, ou de `levels.json`), acumula `maxScore`, zera os contadores, mostra o título, roda a animação do cachorro e chama `startWave()`. | Assíncrona. |
| `startWave()` | Toca `quacking`, incrementa `wave`, marca o início, recarrega as balas e cria os patos com `stage.addDucks(ducks, speed)`. | Nenhum. |
| `shouldWaveEnd()` | A onda termina se o tempo acabou, **ou** se acabou a munição com patos vivos, **ou** se não há mais patos animando. Nunca termina se `wave === 0`, se já estiver terminando ou se o cachorro estiver animando. | Retorna um booleano. |
| `endWave()` | Zera as balas, para o som. Se sobrou pato vivo, conta os perdidos, pinta o céu de rosa e faz os patos fugirem. Senão, limpa e avança. | Nenhum. |
| `goToNextWave()` / `endLevel()` / `goToNextLevel()` | Encadeiam onda → fase → vitória ou derrota. | Nenhum. |
| `levelWon()` | `ducksShot > 0.6 × ducks × waves`. | Booleano. |
| `isWaveTimeUp()` / `waveElapsedTime()` / `outOfAmmo()` | Cálculo do tempo da onda (em segundos, descontando `timePaused`) e da munição. | Booleano ou número. |
| `win()` / `loss()` / `getScoreMessage()` / `showReplay(text)` | Fim de jogo. `getScoreMessage` escolhe a frase pela porcentagem de `score/maxScore`: 100 → "Flawless victory.", <100 → "Close to perfection.", ≤95, ≤85, ≤75 e ≤63 → mensagens cada vez piores. São faixas arbitrárias de "nota" escolhidas pelo autor. | Retornam string ou nada. |
| `load()` | Cria a `Application` do PixiJS com o tamanho da janela e fundo azul, adiciona o canvas ao `body`, carrega a spritesheet com `Assets.load` e chama `onLoad`. | Assíncrona. |
| `onLoad()` | Cria o `Stage`, ajusta a escala, adiciona os links do rodapé, liga os eventos, inicia a fase e o loop. | Nenhum. |
| `animate()` | Registra no `ticker` (chamado a cada frame, cerca de 60 vezes por segundo) a verificação `shouldWaveEnd()` → `endWave()`. | Nenhum. |
| `bindEvents()` | `resize`, `pointerdown` no stage, atalhos de teclado `p`/`m`/`c`/`f`, `fullscreenchange` e eventos do Howler para acompanhar os sons ativos. | Nenhum. |
| `pause()` | Alterna a pausa depois de `setTimeout(..., 40)`. O comentário explica que os 40 ms deixam alguns frames para o texto "unpause" aparecer antes de congelar. Pausa as timelines e os sons ativos. | Nenhum. |
| `mute()`, `fullscreen()`, `openLevelCreator()` (abre `/creator.html`, que também não existe nesta cópia), `scaleToWindow()`, `removeActiveSound(id)` | Utilitários de interface. | — |
| `addFullscreenLink`, `addMuteLink`, `addPauseLink`, `addLinkToLevelCreator` | Criam os textos do rodapé via `hud.createTextBox`. | — |
| Getters e setters `ducksMissed`, `ducksShot`, `bullets`, `score`, `wave`, `gameStatus` | Guardam o valor e **atualizam o HUD**, criando o elemento visual na primeira vez. Os contadores com textura usam `rowMax: 20` (20 ícones por linha) e `max: 20` (patos) ou `max: 80` (balas), que são limites visuais. As fontes de 18px, 14px e 40px são escolhas visuais. | — |

### 6.5 [`src/modules/Stage.js`](DuckHunt-JS/src/modules/Stage.js): cena e detecção de acerto

**Constantes:** `MAX_X = 800` e `MAX_Y = 600` definem o **sistema de coordenadas lógico** do jogo. Tudo é desenhado em 800×600 e depois escalado para a janela. `DUCK_POINTS.ORIGIN` é o ponto de onde os patos saem (centro, embaixo). `DOG_POINTS` traz as posições do cachorro (`UP` = 230 px acima da base; `SNIFF_*` = 130 px acima, a altura da grama). `HUD_LOCATIONS` guarda as posições dos textos, todas em pixels lógicos ajustados à mão. `FLASH_MS = 60` é a duração do "clarão" branco do tiro. **Inferência:** 60 ms são cerca de 3 a 4 frames, o suficiente para ser percebido sem incomodar.

| Método | O que faz |
|---|---|
| `shotsFired(clickPoint, radius)` | **Regra do acerto.** Mostra o clarão, converte o clique para coordenadas lógicas (`getScaledClickLocation`) e conta os patos vivos cuja distância ao clique é menor que `radius` (60 px lógicos em todas as fases, o "raio da explosão" do tiro). Cada pato atingido executa `duck.shot()` e agenda `dog.retrieve()`. Retorna o número de patos atingidos. |
| `getScaledClickLocation(clickPoint)` | Divide `x`/`y` pela escala do stage (de pixels de tela para lógicos). |
| `addDucks(numDucks, speed)` | Cria os patos alternando `red` e `black`, posiciona na origem, adiciona por baixo dos outros elementos (`addChildAt(..., 0)`) e inicia `randomFlight`. |
| `flyAway()` | Para o cachorro, faz ele rir, trava o stage e faz cada pato vivo voar até `(400, -500)` (bem acima da tela). Retorna uma Promise (Bluebird) que resolve quando todos saíram. |
| `preLevelAnimation()` | Cachorro fareja e pula. Retorna uma Promise. |
| `ducksAlive()`, `ducksActive()`, `dogActive()`, `isActive()` | Consultas de estado (booleanos). |
| `clickedReplay` (raio de 200 px), `clickedLevelCreatorLink`, `clickedPauseLink`, `clickedFullscreenLink`, `clickedMuteLink` | Caixas de clique dos links: 110 px de largura e de 30 px acima a 10 px abaixo da âncora, calibradas para o tamanho do texto. |
| `pause()` / `resume()` | Pausam ou retomam as timelines GSAP. |
| `scaleToWindow()` | Escala = `janela / 800` e `janela / 600`. Os eixos são independentes, então a imagem pode distorcer. |
| `_setStage()` | Adiciona árvore (em `100, 237`), fundo, cachorro, clarão, HUD e mira. |
| `lock`/`unlock`/`isLocked`, métodos estáticos `*Location()` | Utilitários. |

### 6.6 [`src/modules/Aim.js`](DuckHunt-JS/src/modules/Aim.js): a mira que a IA move

`DEFAULT_SIZE = 40` (a mira tem 40×40 px) e `DEFAULT_POSITION = 350` (posição inicial perto do centro da área de 800×600).

| Método | O que faz |
|---|---|
| `setPosition(x, y)` | **Usado pela IA.** Posiciona a mira em coordenadas absolutas do stage. |
| `move(x, y)` | Está declarado **duas vezes**, e a segunda declaração (relativa) sobrescreve a primeira (absoluta). Ela soma `(x, y)` à posição atual, limitada por `normalizePosition`. |
| `normalizePosition(x, y)` | Calcula o destino e mantém a posição atual no eixo que ultrapassaria `maxX`/`maxY`. Retorna `{x, y}`. |
| `setSize(w, h)` / `reset()` | Tamanho; volta à posição padrão e se esconde. |

### 6.7 Personagens: [`Character.js`](DuckHunt-JS/src/modules/Character.js), [`Duck.js`](DuckHunt-JS/src/modules/Duck.js), [`Dog.js`](DuckHunt-JS/src/modules/Dog.js)

**`Character`** (base, estende `AnimatedSprite`)
- `constructor({ spriteId, textures, states })`: percorre todas as texturas da spritesheet e agrupa os frames por estado. Por exemplo, `duck/red/left/0.png` vira o estado `left`.
- `set state(value)`: troca a animação. Se o estado tiver só 1 frame, duplica esse frame (o comentário explica que é um contorno para um problema de animação do PixiJS novo). Lança erro se o estado não existir.
- `stopAndClearTimeline()`, `isActive()` e `addToTimeline(item)`: controlam a `TimelineLite` do GSAP (`autoRemoveChildren: true` remove as animações já concluídas).

**`Duck`**
- `DEATH_ANIMATION_SECONDS = 0.6` (tempo da queda) e `RANDOM_FLIGHT_DELTA = 300` (distância mínima, em px lógicos, entre um destino e o próximo, para o voo não ficar "tremendo" no lugar).
- Estados com `animationSpeed: 0.18`, a velocidade de troca de frames (0,18 frame por tick, cerca de 11 frames por segundo a 60 FPS).
- `randomFlight(opts)`: sorteia destinos dentro de `[0, maxX] × [0, maxY]` até achar um a pelo menos 300 px e voa até lá. Ao chegar, chama a si mesmo de novo (voo infinito). Há um erro de digitação, `randomFilghtDelta`, então a opção personalizada nunca é lida e vale sempre o padrão.
- `flyTo({ point, speed, onStart, onComplete })`: cria um *tween* linear com duração `flightAnimationMs + random(0, 300)` ms. A variação aleatória de até 300 ms deixa o voo menos previsível. A direção do sprite vem de `Utils.directionOfTravel`, trocando "bottom" por "top" porque não existem sprites de pato voando para baixo.
- `shot()`: marca como morto, mostra o sprite `shot`, toca `quak` e, depois de `delay: 0.3` s, cai até `maxY` em 0,6 s, toca `thud` e some.
- `set speed(val)`: tabela de 0 a 10 → de 3000 ms a 500 ms por trecho de voo. O comentário brinca que a escala "goes to 11" (referência ao filme *Spinal Tap*). As fases usam velocidades de 5 a 8 (1500 a 800 ms).
- `isActive()`: o pato está ativo se estiver visível ou animando.

**`Dog`**
- `maxRetrieve = 3`: limita a fila de animações de "pegar pato". O comentário diz que é para evitar cadeias de animação intermináveis.
- `sniff`: anda farejando por 2 s com o som `sniff`. `find`: late (`barkDucks`) e pula 100 px em 0,2 s, depois de 0,4 s. `upDownTween`: sobe em 0,4 s, espera 0,5 s e desce (`yoyo`). `retrieve`: mostra 1 ou 2 patos na mão (`single`/`double`). `laugh`: ri quando os patos fogem. `sit`: teleporta sem animação. `isActive`: só conta como ativo se houver pato para buscar.
- `animationSpeed: 0.1`: o cachorro anima mais devagar que o pato.

### 6.8 Fases: [`src/data/levels.json`](DuckHunt-JS/src/data/levels.json) e [`src/libs/levelCreator.js`](DuckHunt-JS/src/libs/levelCreator.js)

`levels.json` define 6 fases com `waves` (ondas), `ducks` (patos por onda), `pointsPerDuck` (100), `speed` (5 a 8), `bullets` (balas por onda), `radius` (60 px, a tolerância do tiro) e `time` (segundos por onda). Os valores são de design do jogo.

`levelCreator.js`:
- `parseLevelQueryString()`: monta uma fase a partir da URL (`?waves=..&ducks=..`). Os padrões são `waves 1`, `ducks 1`, `points 100`, `speed 8`, `bullets 100`, `radius 60` e `time 30`. São valores generosos para testes rápidos, e o `id: -1` marca a fase como "gerada". **Dica para o curso:** uma URL como `?ducks=1&bullets=100&time=60` dá à IA munição de sobra para testar a detecção.
- `urlContainsLevelData()`: retorna `true` se a URL tiver `?`.
- `parseQueryParamAsInt(param)` (interna): `parseInt(..., 10)`, onde `10` é a base decimal.

### 6.9 Interface: [`machine-learning/layout.js`](DuckHunt-JS/machine-learning/layout.js) e [`src/modules/Hud.js`](DuckHunt-JS/src/modules/Hud.js)

**HUD** significa *Heads-Up Display*: as informações sobrepostas à tela do jogo.

**`buildLayout(app)`** (layout.js): cria um `Container` com `y = 50` (abaixo da borda superior) e `zIndex = 1000` (fica por cima de tudo, junto com `app.stage.sortableChildren = true`), com dois textos:
- `Score:` em fonte monoespaçada de 24px, branca com contorno preto (legível sobre o céu);
- `Predictions:` em 16px amarelo (`0xfff666`), com quebra de linha em 420px e posicionado 36px abaixo.

Funções internas:
- `positionHUD()`: alinha o HUD à direita com margem de 16px, recalculada no `resize`.
- `updateHUD(data)`: mostra `data.score` (a confiança da predição em %, não a pontuação do jogo) e as coordenadas arredondadas.

Retorna `{ updateHUD }`.

**`Hud`** (classe do jogo):
- `createTextBox(name, opts)`: cria um `Text` e **define dinamicamente uma propriedade** `name` com `Object.defineProperty`, de modo que `hud.score = 500` atualiza o texto na tela. O padrão é Arial 18px branca com âncora central (0,5; 0,5).
- `createTextureBasedCounter(name, opts)`: o mesmo, mas desenha N ícones (balas, patos) em linhas de `rowMax`, limitados a `max`.

### 6.10 Utilitários

**[`src/libs/utils.js`](DuckHunt-JS/src/libs/utils.js)**
- `pointDistance(p1, p2)`: distância euclidiana `√((x1−x2)² + (y1−y2)²)`. É a base do acerto do tiro e do voo.
- `directionOfTravel(start, end)`: devolve `top-left`, `bottom-left`, `top-right` ou `bottom-right` pelos sinais de `run` (Δx) e `rise` (Δy). Se a inclinação `|rise/run|` for menor que `0.3` (voo quase horizontal, cerca de 17°), devolve só `left` ou `right`. Os limites `1` evitam ruído com deslocamentos sub-pixel.
- `toggleFullscreen()`: entra ou sai da tela cheia com os prefixos antigos de cada navegador (`moz`, `webkit`, `ms`).

**[`src/modules/Sound.js`](DuckHunt-JS/src/modules/Sound.js)**: exporta uma instância única de `Howl` criada a partir de `dist/audio.json` (sprite de áudio com todos os efeitos). Os nomes usados pelo jogo são `quacking`, `gunSound`, `quak`, `thud`, `sniff`, `barkDucks`, `laugh`, `champ` e `loserSound`.

**[`vendor/audiosprite.js`](DuckHunt-JS/vendor/audiosprite.js)**: cópia modificada do pacote `audiosprite` (o comentário cita o PR #49 do projeto original, que corrige a compatibilidade com o Howler). Chama o ffmpeg para juntar os MP3 em um único arquivo e gera o JSON com o início e a duração de cada som. Padrões relevantes: `gap: 1` (1 s de silêncio entre os sons), `bitrate: 128` kbps, `samplerate: 44100` Hz (qualidade de CD) e `channels: 1` (mono, que basta para efeitos sonoros e reduz o tamanho). Só é usado em tempo de build, pela tarefa `npm run audio`.

### 6.11 Glossário de siglas

| Sigla | Significado |
|---|---|
| YOLO | *You Only Look Once*: detector de objetos de passada única |
| COCO | *Common Objects in Context*: dataset com 80 classes de objetos |
| NMS | *Non-Maximum Suppression*: remoção de caixas duplicadas |
| IoU | *Intersection over Union*: sobreposição entre duas caixas |
| SiLU | *Sigmoid Linear Unit*: ativação `x·sigmoid(x)` |
| ReLU | *Rectified Linear Unit*: ativação `max(0, x)` |
| SPPF | *Spatial Pyramid Pooling – Fast* |
| PANet | *Path Aggregation Network* |
| CSP | *Cross Stage Partial* (estrutura do backbone CSP-Darknet) |
| CIoU / BCE / SGD | *Complete IoU* / *Binary Cross-Entropy* / *Stochastic Gradient Descent* (usados no treino do YOLOv5 original, não neste projeto) |
| NHWC | *Number (batch), Height, Width, Channels*: ordem das dimensões do tensor |
| RGB | *Red, Green, Blue* |
| TF.js | TensorFlow.js |
| GPU / WebGL | *Graphics Processing Unit* / *Web Graphics Library* (API de GPU no navegador usada pelo TF.js e pelo PixiJS) |
| CDN | *Content Delivery Network*: de onde o TF.js é baixado |
| HUD | *Heads-Up Display* |
| FPS | *Frames per second* |
| DOM | *Document Object Model* |
| ES6 | ECMAScript 2015 |
| S3 / AWS / ARN / ACL | *Simple Storage Service* / *Amazon Web Services* / *Amazon Resource Name* / *Access Control List* |
| DNS / CNAME / TTL | *Domain Name System* / *Canonical Name* / *Time To Live* |
| MIT | Licença de software do *Massachusetts Institute of Technology* |
