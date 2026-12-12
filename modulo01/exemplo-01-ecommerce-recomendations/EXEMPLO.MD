# Exemplo 01: sistema de recomendação de e-commerce com TensorFlow.js

## 1. O que o projeto faz

É uma aplicação web que roda **inteiramente no navegador**. A tela mostra uma lista de usuários (cada um com idade e histórico de compras) e um catálogo de produtos. Com base nas compras de todos os usuários, uma **rede neural** treinada com TensorFlow.js aprende a estimar a probabilidade de um usuário comprar cada produto. Depois, a lista de produtos é **reordenada** do mais provável para o menos provável.

O comentário de abertura de [src/index.js](src/index.js) resume o objetivo: "Dada uma base de dados de compras de clientes, ordenar a lista de produtos com maior probabilidade de comprarem. Se for um cliente novo, deve ser levado em consideração os atributos de outros compradores com perfil similar."

### Fluxo de ponta a ponta

1. O navegador abre [index.html](index.html). A página carrega o Bootstrap, o Bootstrap Icons e o `tfjs-vis` por CDN (*Content Delivery Network*, rede de distribuição de conteúdo) e, por fim, o módulo [src/index.js](src/index.js).
2. O `index.js` cria os *services*, as *views* e um **Web Worker** ([src/workers/modelTrainingWorker.js](src/workers/modelTrainingWorker.js)), uma segunda thread de JavaScript.
3. Os usuários de [data/users.json](data/users.json) são lidos e gravados no `sessionStorage`. Logo em seguida, **o primeiro treino começa sozinho** (`w.triggerTrain(users)`), sem clique.
4. Dentro do worker:
   - os produtos de [data/products.json](data/products.json) são carregados;
   - é montado um **contexto**: mínimos e máximos de idade e preço, índice de cada categoria e cor e a idade média dos compradores de cada produto;
   - cada produto e cada usuário vira um **vetor de números** (normalização min-max e one-hot, multiplicados por pesos);
   - são gerados pares (usuário, produto) com rótulo 1 (comprou) ou 0 (não comprou);
   - a rede é treinada por 100 épocas. A cada época, a perda (*loss*) e a acurácia vão para a thread principal, que desenha os gráficos no painel do `tfjs-vis`.
5. No fim do treino, o worker envia `training:complete`.
6. Quando o aluno escolhe uma pessoa no `<select>`, o `ProductController` dispara `recommend`. O `WorkerController` repassa o pedido ao worker, que calcula uma pontuação por produto (`model.predict`) e devolve a lista ordenada. A view redesenha os cards nessa ordem.
7. O aluno pode "comprar" (**Buy Now**) ou remover compras (clicando em uma compra passada). Isso altera o `sessionStorage`. O botão **Train Model** retreina com os dados alterados, e **Run Recommendation** recalcula as recomendações do usuário selecionado.

Em [src/index.js](src/index.js) é acrescentado um usuário fictício, **Josézin da Silva** (id 99, 30 anos, sem compras). Como não comprou nada, ele não entra no treino e a recomendação dele depende só da idade. É o caso do "cliente novo", chamado em ML de *cold start* (partida a frio).

### Como executar

```bash
cd modulo01/exemplo-01-ecommerce-recomendations
npm ci          # ou npm install; instala apenas o browser-sync
npm start       # abre o servidor em http://localhost:3000
```

- O [README.md](README.md) fala em `http://localhost:8080`, mas o script `start` usa `--port 3000`. A porta correta é a **3000**.
- É preciso internet: TensorFlow.js, tfjs-vis, Bootstrap e Bootstrap Icons vêm de CDN.
- Abrir o `index.html` direto pelo sistema de arquivos (`file://`) **não funciona**: o código usa `fetch` e caminhos absolutos (`/src/...`, `/data/...`), que exigem um servidor HTTP com a raiz na pasta do projeto.

---

## 2. Arquitetura e por que foi escolhida

### MVC (*Model-View-Controller*, Modelo-Visão-Controlador) com ES modules puros

| Camada | Pasta | Responsabilidade |
|---|---|---|
| *Model / Service* | [src/service/](src/service/) | Acesso aos dados: JSON via `fetch` e `sessionStorage` |
| *View* | [src/view/](src/view/) | Manipulação do DOM (*Document Object Model*) e templates HTML |
| *Controller* | [src/controller/](src/controller/) | Liga views, services e eventos; não mexe no DOM |
| Eventos | [src/events/](src/events/) | Barramento de eventos (`CustomEvent` disparado no `document`) |
| Worker | [src/workers/](src/workers/) | Todo o ML (*Machine Learning*, aprendizado de máquina): pré-processamento, treino e predição |

- **Por que MVC?** Para separar a tela da lógica. O próprio worker comenta: "há separação entre a parte visual e a lógica de treinamento/teste". Cada controller recebe suas dependências pelo construtor (`static init(deps)`), o que é uma forma simples de **injeção de dependência**: fica explícito do que cada classe precisa.
- **Por que sem framework e sem bundler?** Não há justificativa escrita. Provavelmente é para manter o exemplo didático: o navegador carrega os arquivos diretamente com `type="module"`, sem etapa de build.

### Barramento de eventos

Os controllers não se chamam entre si. Eles publicam e assinam eventos cujos nomes estão em [src/events/constants.js](src/events/constants.js), por meio da classe estática [src/events/events.js](src/events/events.js). Assim o `ProductController` pede uma recomendação sem saber que existe um `WorkerController`. Esse padrão é conhecido como *publish/subscribe* (publicar/assinar).

### Web Worker (multithreading)

Do comentário em [src/index.js](src/index.js): "Projeto rodará no navegador, com processamento massivo de CPU, usaremos Multithreading em JavaScript. Todo processo da rede neural ocorrerá em segundo plano e o processo principal do navegador vai ser responsável apenas por atualizar os dados."

Se o treino rodasse na *main thread*, a página congelaria até ele terminar. Por isso treino e predição ficam no worker, e as duas threads conversam só por `postMessage`:

- **UI → worker:** `{ action: 'train:model', users }` ou `{ action: 'recommend', user }`
- **worker → UI:** `{ type: 'progress:update' | 'training:log' | 'training:complete' | 'recommend', ... }`

O [WorkerController](src/controller/WorkerController.js) traduz essas mensagens em eventos da aplicação e vice-versa.

### O modelo de ML

**Formulação do problema:** classificação **binária** sobre o par (usuário, produto). A pergunta que a rede responde é: "este usuário compraria este produto?". A entrada é `[vetorUsuário (14) | vetorProduto (14)]`, ou seja, **28 números**, e a saída é um número entre 0 e 1.

**Por que 14 posições?** `dimensions = 2 + numCategories + numColors`: preço + idade + 4 categorias (eletrônicos, vestuário, calçados, acessórios) + 8 cores (preto, prata, azul, branco, vermelho, bege, cinza, marrom). Esses números saem dos dados atuais; se o catálogo mudar, a dimensão muda junto.

**Como um produto vira vetor** (`encodeProduct`):

| Posição | Feature | Transformação | Peso |
|---|---|---|---|
| 0 | preço | min-max (0 a 1) | × 0.2 |
| 1 | idade média de quem comprou o produto | min-max (0 a 1) | × 0.1 |
| 2–5 | categoria | one-hot | × 0.4 |
| 6–13 | cor | one-hot | × 0.3 |

**Como um usuário vira vetor** (`encodeUser`):

- **com compras:** a **média** dos vetores dos produtos que ele comprou. O usuário passa a ser "o produto médio que ele costuma comprar";
- **sem compras:** `[0, idadeNormalizada × 0.1, 0, 0, ...]`, porque a idade é a única informação disponível.

**Camadas** (`configureNeuralNetAndTrain`):

| Camada | Unidades | Ativação | Justificativa (comentários do código) |
|---|---|---|---|
| Dense (entrada) | 128 | ReLU | "muitos 'olhos' para detectar padrões"; recebe `inputShape: [28]` |
| Dense (oculta 1) | 64 | ReLU | "começa a comprimir informação" |
| Dense (oculta 2) | 32 | ReLU | "destilando as informações mais importantes" |
| Dense (saída) | 1 | Sigmoid | "retornar apenas uma pontuação de recomendação" entre 0 e 1 |

- **Dense** (camada densa, ou totalmente conectada): cada neurônio recebe todas as saídas da camada anterior.
- **ReLU** (*Rectified Linear Unit*, unidade linear retificada): `max(0, x)`. Zera os negativos e mantém os positivos. É ela que dá à rede a **não-linearidade**, sem a qual várias camadas equivaleriam a uma só conta linear.
- **Sigmoid** (sigmoide): `1 / (1 + e^-x)`. Espreme qualquer número no intervalo (0, 1), por isso a saída pode ser lida como probabilidade de compra.
- O formato de funil (128 → 64 → 32 → 1) é comum. O próprio código admite: "Especialistas em ML podem não aprovar. Foram adicionadas camadas para o modelo se adaptar mais". Para só 50 exemplos de treino, a rede é grande (cerca de 14 mil pesos) e tende a **decorar** os dados em vez de generalizar (*overfitting*, ou sobreajuste).

**Compilação:**

- **Otimizador `adam(0.01)`**: Adam (*Adaptive Moment Estimation*, estimativa adaptativa de momentos) ajusta automaticamente o passo de cada peso. É a escolha padrão por ser robusto. A taxa de aprendizado **0.01** é dez vezes o padrão (0.001); provavelmente foi escolhida para convergir rápido num conjunto minúsculo.
- **Loss `binaryCrossentropy`** (entropia cruzada binária): a função de perda própria para saída sigmoide com rótulo 0/1. Pune muito uma previsão confiante e errada (por exemplo, dizer 0.99 quando a resposta é 0).
- **Métrica `accuracy`** (acurácia): fração de acertos com limiar de 0.5. No TF.js ela aparece nos logs com o nome `acc` (por isso o código lê `logs.acc`).

**Treino (`model.fit`):** `epochs: 100`, `batchSize: 32`, `shuffle: true`. Os valores são explicados na seção 6.

---

## 3. Pacotes utilizados

### Dependências do `package.json`

| Pacote | Versão | Para que serve | O que o projeto usa |
|---|---|---|---|
| `browser-sync` | `^3.0.4` (lock: 3.0.4) | Servidor estático de desenvolvimento que recarrega o navegador quando um arquivo muda | Apenas a CLI (*Command Line Interface*, interface de linha de comando), no script `start` |

### Bibliotecas carregadas por CDN (não aparecem no `package.json`)

| Biblioteca | Versão | Onde | Para que serve | O que o projeto usa |
|---|---|---|---|---|
| `@tensorflow/tfjs` | 4.22.0 | `import` no topo do [worker](src/workers/modelTrainingWorker.js) | Tensores e redes neurais em JavaScript | `tf.sequential`, `tf.layers.dense`, `tf.train.adam`, `model.compile`, `model.fit`, `model.predict`, `tf.tensor1d`, `tf.tensor2d`, `tf.oneHot`, `tf.concat1d`, `tf.stack`, `tf.zeros`, `.mean`, `.reshape`, `.cast`, `.mul`, `.dataSync` |
| `@tensorflow/tfjs-vis` | 1.5.1 | `<script>` em [index.html](index.html) | Painel lateral (*visor*) com gráficos do treino | `tfvis.visor().open()`, `tfvis.render.linechart` |
| `bootstrap` (CSS) | 5.3.0-alpha1 | `<link>` em [index.html](index.html) | Grid, cards, botões | Classes `row`, `col-md-*`, `card`, `btn`, `badge`, `form-select`, `spinner-border` |
| `bootstrap-icons` | 1.11.0 | `<link>` em [index.html](index.html) | Ícones | `bi-cpu`, `bi-chevron-down/up`, `bi-x-circle`, `bi-check-circle-fill` |

> O `tf.min.js` é um bundle UMD (*Universal Module Definition*, definição universal de módulo). Importado com `import "..."`, ele não exporta nada: só cria a variável global `tf` dentro do worker. Por isso o código usa `tf.` sem `import { ... }`.

### Dependências transitivas relevantes (do `package-lock.json`)

| Pacote | Versão | Papel dentro do `browser-sync` |
|---|---|---|
| `connect` | 3.6.6 | Servidor HTTP baseado em *middlewares* |
| `serve-static` | 1.16.2 | Entrega os arquivos estáticos da pasta |
| `chokidar` | 3.6.0 | Observa mudanças nos arquivos (`-w` / `--files`) |
| `socket.io` | 4.8.1 | Canal servidor ↔ navegador usado para mandar o *reload* |
| `browser-sync-client` / `browser-sync-ui` | 3.0.4 | Script injetado na página e painel de controle (porta 3001 por padrão) |
| `http-proxy` | 1.18.1 | Usado só no modo proxy, que este projeto não usa |

---

## 4. Scripts e configuração

### `package.json`

| Campo | Valor | Explicação |
|---|---|---|
| `type` | `"module"` | Faz o Node tratar `.js` como ES modules. No navegador quem decide isso é o `type="module"` do `<script>` e do `new Worker(..., { type: "module" })` |
| `main` | `"index.js"` | Herdado do `npm init`. Não existe `index.js` na raiz; o ponto de entrada real é `src/index.js`, carregado pelo HTML |

**`npm start`**

```
browser-sync -w . --server --files 'index.html, data/*.json, js/*.js' --port 3000
```

| Parte | Significado |
|---|---|
| `browser-sync` | Executa a CLI instalada em `node_modules/.bin` |
| `-w` | Atalho de `--watch`: observa os arquivos servidos e recarrega o navegador quando mudam |
| `.` | Diretório base: a raiz do projeto. Por isso `/src/...` e `/data/...` funcionam como caminhos absolutos |
| `--server` | Modo servidor estático (serve a pasta, sem fazer proxy para outro servidor) |
| `--files '...'` | Padrões extras a observar. `js/*.js` não corresponde a nenhuma pasta (o código está em `src/`); provavelmente é resto de uma versão anterior. Na prática, `src/` é coberto pelo `-w` |
| `--port 3000` | Porta HTTP da aplicação. O painel do browser-sync fica na porta seguinte (3001) |

**`npm test`**: o placeholder padrão do npm. Imprime "Error: no test specified" e sai com código 1, porque o projeto não tem testes.

### Outros arquivos

- [.gitignore](.gitignore): o modelo padrão do GitHub para Node (ignora `node_modules/`, `.env*`, `dist`, caches etc.).
- Não há webpack, tsconfig, ESLint nem docker-compose.

---

## 5. Estrutura de pastas e arquivos

```
exemplo-01-ecommerce-recomendations/
├── index.html                 # Página única: layout, CDNs e <script type="module" src="./src/index.js">
├── style.css                  # Estilos de cards, compras passadas, destaque de compra nova
├── package.json               # Script start (browser-sync) e devDependency
├── package-lock.json          # Versões travadas
├── README.md                  # Descrição original, em inglês e parcialmente desatualizada (porta 8080, ML como "futuro")
├── refs.txt                   # Links de referência (TF.js, RL no navegador, visualização de redes, banco vetorial)
├── demo.png                   # Captura de tela da aplicação
├── aula/                      # Material de aula (AULA.MD e transcrição .docx)
├── data/
│   ├── products.json          # 10 produtos: id, name, category, price (39.99 a 199.99), color
│   └── users.json             # 5 usuários (22 a 30 anos) com 12 compras no total
└── src/
    ├── index.js               # Ponto de entrada: instancia tudo, cria o worker e dispara o 1º treino
    ├── events/
    │   ├── constants.js       # Nomes dos eventos da UI (events) e das mensagens do worker (workerEvents)
    │   └── events.js          # Classe estática com pares on*/dispatch* sobre CustomEvent
    ├── service/
    │   ├── UserService.js     # Usuários: carrega o JSON e faz CRUD no sessionStorage
    │   └── ProductService.js  # Produtos: lê o JSON
    ├── controller/
    │   ├── WorkerController.js        # Ponte entre eventos da app e postMessage do worker
    │   ├── ModelTrainingController.js # Botões Train / Run Recommendation e progresso
    │   ├── ProductController.js       # Lista de produtos, compra, render das recomendações
    │   ├── UserController.js          # Seleção de usuário, adicionar/remover compra
    │   └── TFVisorController.js       # Liga os logs de treino aos gráficos
    ├── view/
    │   ├── View.js                    # Classe base: loadTemplate e replaceTemplate ({{chave}})
    │   ├── ModelTrainingView.js       # Botões de treino/recomendação e "All Users Purchase Data"
    │   ├── ProductView.js             # Grade de cards e botões Buy Now
    │   ├── UserView.js                # <select> de usuários, idade e compras passadas
    │   ├── TFVisorView.js             # Gráficos de acurácia e perda no tfjs-vis
    │   └── templates/
    │       ├── product-card.html      # Card de produto
    │       └── past-purchase.html     # Item de compra passada (clique remove)
    └── workers/
        └── modelTrainingWorker.js     # Todo o ML: contexto, codificação, treino e recomendação
```

---

## 6. Funções, em ordem de relevância

### 6.1 [src/workers/modelTrainingWorker.js](src/workers/modelTrainingWorker.js): o coração do projeto

#### Estado e constantes globais

- `_globalCtx`: guarda o contexto do último treino (mínimos, máximos, índices e vetores dos produtos) para `recommend` reaproveitar. O comentário diz: "O ideal é que esteja em um BD de Vetores" (BD = Banco de Dados).
- `_model`: a rede treinada; `null` até o primeiro treino acabar.
- `WEIGHTS = { category: 0.4, color: 0.3, price: 0.2, age: 0.1 }`: pesos que **multiplicam** cada grupo de features antes de entrar na rede. Somam 1.0 e foram definidos à mão. O comentário diz "categoria item mais importante, depois preço, depois idade", mas nos números a cor (0.3) fica acima do preço (0.2). Na prática, um peso maior faz aquela feature ocupar uma faixa de valores maior no vetor e, por isso, chamar mais a atenção da rede no começo do treino.

#### `trainModel({ users })`

Orquestra o treino. É chamada quando chega a mensagem `train:model`.

- **Parâmetro:** `users`, array de usuários com `purchases`.
- **Passos:** envia progresso 1 → busca `/data/products.json` → `makeContext` → pré-calcula `productVectors` (nome, metadados e vetor de cada produto) → salva tudo em `_globalCtx` → `createTrainingData` → `configureNeuralNetAndTrain` → guarda o resultado em `_model`.
- **Valores fixos:**
  - `progress: 1` no início e `progress: 100` no fim. Não existe progresso intermediário real; o 100 é o valor que a view usa para reabilitar o botão.
  - `setTimeout(..., 1000)`: espera 1 segundo antes de avisar que terminou. Provavelmente é só efeito visual, para o spinner e os gráficos ficarem visíveis.
- **Retorno:** nada; comunica-se por `postMessage`.

#### `configureNeuralNetAndTrain(trainData)`

Cria, compila e treina a rede (camadas detalhadas na seção 2).

- **Parâmetro:** `trainData = { xs, ys, inputDimension }`.
- **Retorno:** `Promise<tf.Sequential>`, o modelo treinado.
- **Valores fixos:**
  - `units: 128 / 64 / 32 / 1`: funil que comprime a informação. O 1 final é porque só há uma saída (a pontuação).
  - `adam(0.01)`: taxa de aprendizado alta para convergir rápido com poucos dados.
  - `epochs: 100`: quantas vezes a rede passa por todo o conjunto de treino. Com 50 exemplos isso leva poucos segundos; provavelmente foi escolhido para as curvas de acurácia e perda ficarem bem visíveis nos gráficos.
  - `batchSize: 32`: quantos exemplos são vistos antes de cada ajuste dos pesos. Com 50 exemplos, são 2 lotes por época (32 + 18). 32 é o padrão mais comum no TF.js e no Keras.
  - `shuffle: true`: embaralha os exemplos a cada época, para a rede não aprender a ordem dos dados.
  - `callbacks.onEpochEnd`: ao fim de cada época, envia `{ type: 'training:log', epoch, loss, accuracy: logs.acc }` para desenhar os gráficos.

#### `recommend(user, ctx)`

Gera a lista de recomendações de um usuário.

- **Parâmetros:** `user` (objeto com `age` e `purchases`). O `ctx` é recebido mas **não é usado**: a função lê `_globalCtx` direto.
- **Passos:** se não há modelo, sai → `encodeUser` → para cada produto, monta `[...userVector, ...productVector]` (28 números) → `tf.tensor2d` com formato `[10, 28]` → `_model.predict` → `dataSync()` traz as pontuações para um array JS → junta cada pontuação ao seu produto (`score`) → ordena do maior para o menor → `postMessage({ type: 'recommend', user, recommendations })`.
- **Retorno:** nada (a resposta vai por mensagem).
- O comentário descreve como isso escalaria num e-commerce real: guardar os vetores num banco vetorial (Postgres com pgvector, Neo4j, Pinecone, ChromaDB), buscar os "200 produtos mais próximos" do vetor do usuário e rodar `predict` só neles. O 200 é apenas ilustrativo.

#### `createTrainingData(context)`

Monta o conjunto de treino.

- **Parâmetro:** `context`, retorno de `makeContext`.
- **Lógica:** para cada usuário **com compras** (o `filter` exclui quem não comprou) e para cada produto, cria a entrada `[userVector | productVector]` e o rótulo "este usuário comprou este produto?". Com os dados atuais: 5 usuários × 10 produtos = **50 exemplos**, dos quais **12 positivos**.
- **Retorno:** `{ xs: tensor2d[50, 28], ys: tensor2d[50, 1], inputDimension: 28 }`. `context.dimensions * 2` = vetor do usuário + vetor do produto.
- **Ponto de atenção:** `user.purchases.some(p => p.name === product.name ? 1 : 0)` devolve `true`/`false`, não `1`/`0`: o ternário está dentro do callback e o `some` converte tudo para booleano. O treino funciona, mas a forma mais clara seria `user.purchases.some(...) ? 1 : 0`.

#### `makeContext(products, users)`

Calcula tudo o que a normalização vai precisar.

- **Retorno:** `{ products, users, colorsIndex, categoriesIndex, productAvgAgeNorm, minAge, maxAge, minPrice, maxPrice, numCategories, numColors, dimensions }`.
- `colorsIndex` / `categoriesIndex`: mapeiam nome → posição (ex.: `{ preto: 0, prata: 1, ... }`) para o one-hot. O `new Set` elimina repetições.
- `productAvgAgeNorm`: para cada produto, a **idade média de quem o comprou**, já normalizada. Se ninguém comprou, usa `midAge = (minAge + maxAge) / 2`, o meio da faixa, um valor neutro que não puxa o produto nem para "jovem" nem para "velho".
- `dimensions: 2 + categorias + cores`: o 2 são as posições fixas de preço e idade.

#### `encodeProduct(product, context)`

Transforma um produto num tensor 1D de 14 posições (tabela na seção 2).

- `cProductAvgAgeNorm ?? 0.5`: se o produto não estiver no mapa, usa 0.5, o meio da escala 0 a 1 (mesmo raciocínio neutro do `midAge`).
- **Retorno:** `tf.Tensor1D` produzido por `tf.concat1d([price, age, category, color])`.

#### `encodeUser(user, context)`

Transforma um usuário num tensor `[1, 14]`.

- **Com compras:** `tf.stack(compras codificadas).mean(0)`. O `stack` empilha os vetores numa matriz (uma linha por compra) e `mean(0)` tira a média de cada coluna. Repare: na posição "idade" entra a média das idades médias dos produtos comprados, **não a idade do próprio usuário**.
- **Sem compras:** zeros em tudo, exceto a idade normalizada × 0.1. É o tratamento do *cold start*: a rede só consegue comparar a idade da pessoa com a "idade média de quem compra cada produto".
- `reshape([1, dimensions])`: dá o formato de "uma linha" esperado nas operações seguintes.
- **Inconsistência nos dados:** `encodeUser` codifica os dados que estão **dentro da compra**, não os do catálogo. Em [data/users.json](data/users.json), a "Camiseta Estampada" da Camila está como `vermelho` (no catálogo é `branco`), e o "Tênis Esportivo" de Diego e Eduarda está como `branco` (no catálogo é `vermelho`). Isso distorce levemente o vetor desses usuários.

#### `normalize(value, min, max)`

Normalização **min-max**: `(value - min) / (max - min || 1)`. Leva qualquer valor para o intervalo 0 a 1, para nenhuma feature dominar as outras só por ter números maiores (preço na casa das centenas versus idade na casa das dezenas). O `|| 1` evita divisão por zero quando todos os valores são iguais. Exemplo do próprio comentário: preço 129.99 com mínimo 39.99 e máximo 199.99 vira 0.56.

#### `oneHotWeighed(index, length, weight)`

`tf.oneHot(index, length).cast("float32").mul(weight)`. **One-hot** ("um quente", ou um ativo) é um vetor de zeros com um único 1 na posição da categoria. O `cast("float32")` é necessário porque `oneHot` gera inteiros (`int32`) e a multiplicação por 0.4 precisa de ponto flutuante; o `mul(weight)` aplica o peso.

#### `handlers` e `self.onmessage`

Tabela de despacho: `{ 'train:model': trainModel, 'recommend': d => recommend(d.user, _globalCtx) }`. O `onmessage` separa `action` do resto dos dados e chama o handler certo. Ações desconhecidas são ignoradas.

#### Observação sobre memória

O worker nunca libera tensores (`tf.tidy` ou `.dispose()`), nem o modelo anterior ao retreinar. Num exemplo pequeno isso não aparece; numa aplicação real, a memória do TF.js cresceria a cada treino e a cada recomendação.

---

### 6.2 [src/controller/WorkerController.js](src/controller/WorkerController.js)

- **`setupCallbacks()`**: a ponte entre UI e worker.
  - `onTrainModel` → zera `#alreadyTrained` e chama `triggerTrain`.
  - `onTrainingComplete` → marca `#alreadyTrained = true`.
  - `onRecommend` → só repassa o pedido se já houver modelo treinado, evitando `predict` sem modelo.
  - `worker.onmessage` → converte `progress:update`, `training:complete`, `tfvis:data`, `training:log` e `recommend` nos `dispatch*` correspondentes. Os tipos em `eventsToIgnoreLogs` não são impressos no console, para não poluí-lo (seriam 100 linhas por treino).
- **`triggerTrain(users)`**: `postMessage({ action: 'train:model', users })`.
- **`triggerRecommend(user)`**: `postMessage({ action: 'recommend', user })`.
- **`static init(deps)` / `init()`**: fábrica e inicialização, o mesmo padrão de todos os controllers.

### 6.3 [src/controller/ModelTrainingController.js](src/controller/ModelTrainingController.js) (classe `ModelController`)

- **`handleTrainModel()`**: lê os usuários atuais do `sessionStorage` (com as compras adicionadas ou removidas) e dispara `training:train`.
- **`handleRunRecommendation()`**: busca a versão mais recente do usuário selecionado e dispara `recommend`.
- **`setupCallbacks()`**: registra os cliques dos botões. Só habilita **Run Recommendation** quando há usuário selecionado **e** modelo treinado (os flags `#currentUser` e `#alreadyTrained`). Também escuta `users:updated` e `model:progress-update`.
- **`handleTrainingProgressUpdate(progress)`**: repassa o progresso à view.
- **`refreshUsersPurchaseData({ users })`**: redesenha a lista "All Users Purchase Data".

### 6.4 [src/controller/ProductController.js](src/controller/ProductController.js)

- **`init()`**: carrega os produtos e desenha a grade com os botões desabilitados (`render(products, true)`), já que nenhum usuário está selecionado.
- **`setupEventListeners()`**: ao selecionar um usuário, guarda-o, habilita os botões **e dispara `recommend` automaticamente**, de modo que a lista se reordena sem clicar em **Run Recommendation** (se o modelo já estiver treinado). Em `recommendations:ready`, redesenha os cards na ordem recebida.
- **`handleBuyProduct(product)`**: dispara `purchase:added` com o usuário atual e o produto.
- **`setupCallbacks()`**: registra o callback de compra na view.
- O construtor recebe `userService` do `index.js`, mas não o utiliza.

### 6.5 [src/controller/UserController.js](src/controller/UserController.js)

- **`renderUsers(nonTrainedUser)`**: recarrega `users.json` (o que reinicia o `sessionStorage`), insere o usuário sem compras no início, preenche o `<select>`, registra os callbacks e dispara `users:updated`.
- **`handlePurchaseAdded({ user, product })`**: adiciona a compra, persiste, insere o item na tela e dispara `users:updated`.
- **`handlePurchaseRemove({ userId, product })`**: remove a primeira compra com o mesmo `id`, persiste e dispara `users:updated`.
- **`handleUserSelect(userId)`**: busca o usuário, dispara `user:selected` e mostra os detalhes.
- **`displayUserDetails(user)`**: preenche a idade e as compras passadas.
- **`setupCallbacks()` / `setupPurchaseObserver()` / `getSelectedUserId()`**: ligações com a view e utilitários.
- **Valores fixos (em [src/index.js](src/index.js)):** `id: 99` para o Josézin, provavelmente um número alto o bastante para não colidir com os ids 1 a 5 do JSON; `age: 30`, que coincide com a idade máxima dos dados (Camila), então a idade normalizada dele é 1.0.

### 6.6 [src/controller/TFVisorController.js](src/controller/TFVisorController.js)

- **`setupCallbacks()`**: ao iniciar um treino, limpa os dados dos gráficos (`resetDashboard`); a cada log de época, chama `handleTrainingLog`.

### 6.7 [src/service/UserService.js](src/service/UserService.js)

Persiste os usuários no **`sessionStorage`** com a chave `'ew-academy-users'` (o prefixo "ew" provavelmente são as iniciais do autor do curso). O `sessionStorage` dura enquanto a aba estiver aberta, então as compras simuladas não vazam entre sessões.

- **`getDefaultUsers()`**: `fetch('./data/users.json')`, grava no storage e retorna os usuários.
- **`getUsers()`**: lê do storage.
- **`getUserById(id)`**: `find` por `id`.
- **`updateUser(user)`**: faz *merge* do usuário na posição encontrada e grava.
- **`addUser(user)`**: insere no início da lista.
- **`#getStorage()` / `#setStorage(data)`**: `JSON.parse` / `JSON.stringify`. O `#` torna os métodos privados.

### 6.8 [src/service/ProductService.js](src/service/ProductService.js)

- **`getProducts()`**: `fetch('./data/products.json')`.
- **`getProductById(id)`** e **`getProductsByIds(ids)`**: filtros auxiliares, **não usados** no código atual.

### 6.9 Views (utilitários de DOM)

**[src/view/TFVisorView.js](src/view/TFVisorView.js)**

- **constructor**: `tfvis.visor().open()` abre o painel lateral de gráficos assim que a página carrega.
- **`handleTrainingLog({ epoch, loss, accuracy })`**: acumula os pontos e redesenha dois gráficos de linha na aba "Treinamento". Valores fixos: `width: '49%'` (os dois gráficos lado a lado com uma pequena folga) e `height: 300` px.
- **`resetDashboard()`**: zera os arrays.
- **`renderData(data)`**: guarda pesos, catálogo e usuários, mas **ninguém a chama** (resquício).

**[src/view/ModelTrainingView.js](src/view/ModelTrainingView.js) (classe `ModelView`)**

- **`updateTrainingProgress(progress)`**: desabilita o botão e mostra um spinner com "Training..."; quando `progress === 100`, reabilita e troca o texto para "Train Recommendation Model".
- **`enableRecommendButton()`**: habilita **Run Recommendation**.
- **`renderAllUsersPurchases(users)`**: cria um *badge* por compra de cada usuário.
- **`attachEventListeners()`**: cliques nos botões e abre/fecha a lista de compras alternando as setas `bi-chevron-down/up`. A altura máxima de 400 px da lista está no próprio HTML.
- **`registerTrainModelCallback` / `registerRunRecommendationCallback`**: guardam os callbacks.

**[src/view/ProductView.js](src/view/ProductView.js)**

- **`render(products, disableButtons = true)`**: preenche o template de cada card e reatribui os listeners. Se o template ainda não carregou, não faz nada; como `init()` carrega o template de forma assíncrona, a primeira renderização depende de o template chegar antes dos produtos (provavelmente sempre chega, por ser um arquivo pequeno buscado primeiro).
- **`attachBuyButtonListeners()`**: no clique, mostra "Added" por **500 ms** (meio segundo, tempo de feedback visual) e chama o callback de compra.
- **`setButtonsState(disabled)`** / **`onUserSelected(user)`**: habilitam ou desabilitam os botões **Buy Now**.
- **`init()`**: carrega `product-card.html`.

**[src/view/UserView.js](src/view/UserView.js)**

- **`renderUserOptions(users)`**: acrescenta os `<option>` ao `<select>`.
- **`renderUserDetails(user)`**: mostra a idade.
- **`renderPastPurchases(list)`**: mostra as compras passadas ou "No past purchases found.".
- **`addPastPurchase(product)`**: insere a compra no topo com a classe `past-purchase-highlight` durante **1000 ms**.
- **`attachPurchaseClickHandlers()`**: no clique, chama o callback de remoção, faz um *fade* de 0.5 s e remove o elemento depois de **500 ms**, o mesmo tempo da transição.
- **`attachUserSelectListener()`**: converte o valor do `<select>` em `Number`, ou limpa a tela se o valor estiver vazio.
- **`getSelectedUserId()`**: devolve o id selecionado ou `null`.

**[src/view/View.js](src/view/View.js)**: classe base.

- **`loadTemplate(path)`**: busca o HTML com `fetch` e devolve o texto.
- **`replaceTemplate(template, data)`**: troca cada `{{chave}}` pelo valor, usando `RegExp` com a flag `g` (*global*, substitui todas as ocorrências).

### 6.10 [src/events/events.js](src/events/events.js) e [src/events/constants.js](src/events/constants.js)

- **Pares `onX(callback)` / `dispatchX(data)`**: `document.addEventListener` e `document.dispatchEvent(new CustomEvent(nome, { detail }))`. O payload sempre viaja em `event.detail`.
- **`constants.js`**: `events` (eventos da UI, no formato `domínio:ação`) e `workerEvents` (mensagens trocadas com o worker).
- **Pontos de atenção:**
  - `onTFVisLogs`, `dispatchTFVisLogs`, `onTFVisorData` e `dispatchTFVisorData` usam `events.tfvisLogs` e `events.tfvisData`, chaves que **não existem** em `events`. O nome do evento vira a string `"undefined"`. Funciona por coincidência (quem dispara e quem escuta usam o mesmo nome errado), mas os dois eventos acabam compartilhando esse nome.
  - `onProgressUpdate` está declarado duas vezes; a segunda definição, idêntica, sobrescreve a primeira.
  - O worker nunca envia `tfvis:data`, e ninguém escuta `onTFVisorData`.

### 6.11 [src/index.js](src/index.js): composição

Não declara funções; é o *composition root*, o lugar onde todas as peças são montadas. Instancia services e views, cria o worker com `new Worker("/src/workers/modelTrainingWorker.js", { type: "module" })` (o `type: "module"` é o que permite usar `import` dentro do worker), conecta o `WorkerController`, **dispara o primeiro treino** com os usuários padrão e inicializa os demais controllers. Usa *top-level await* (`await userService.getDefaultUsers()`), permitido porque o script é um módulo. Por último, chama `renderUsers` passando o Josézin (id 99, 30 anos, sem compras).
