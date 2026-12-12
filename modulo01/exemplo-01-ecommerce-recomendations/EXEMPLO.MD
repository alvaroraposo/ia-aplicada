# Exemplo 01: sistema de recomendação de e-commerce com TensorFlow.js

## 1. O que o projeto faz

É uma aplicação web que roda **inteiramente no navegador**. Ela mostra uma lista de usuários (cada um com idade e histórico de compras) e um catálogo de produtos. A partir das compras de todos os usuários, uma **rede neural** treinada com TensorFlow.js aprende a estimar a probabilidade de um usuário comprar cada produto. Em seguida, a lista de produtos é **reordenada** do mais provável para o menos provável.

O comentário de abertura de [src/index.js](src/index.js) resume o objetivo: "Dada uma base de dados de compras de clientes, ordenar a lista de produtos com maior probabilidade de comprarem. Se for um cliente novo, deve ser levado em consideração os atributos de outros compradores com perfil similar."

### Fluxo de ponta a ponta

1. O navegador carrega [index.html](index.html). Ele inclui o Bootstrap e o `tfjs-vis` por CDN (Content Delivery Network, rede de distribuição de conteúdo) e o módulo [src/index.js](src/index.js).
2. O `index.js` cria os *services*, as *views* e um **Web Worker** ([src/workers/modelTrainingWorker.js](src/workers/modelTrainingWorker.js)).
3. Os usuários de [data/users.json](data/users.json) são carregados e gravados no `sessionStorage`. Em seguida, **o treinamento começa automaticamente** (`w.triggerTrain(users)`).
4. No worker:
   - os produtos de [data/products.json](data/products.json) são carregados;
   - é montado um **contexto** com mínimos e máximos, índices de categorias e cores e a idade média dos compradores de cada produto;
   - cada produto e cada usuário vira um **vetor numérico** (normalização min-max e one-hot com pesos);
   - são gerados pares (usuário, produto) com o rótulo 1 (comprou) ou 0 (não comprou);
   - a rede é treinada por 100 épocas. A cada época, a perda e a acurácia são enviadas para a thread principal, que desenha os gráficos no painel do `tfjs-vis`.
5. Ao final, o worker avisa `training:complete`.
6. O usuário escolhe uma pessoa no `<select>`. O `ProductController` dispara `recommend`, o `WorkerController` repassa o pedido ao worker, o worker calcula uma pontuação para cada produto (`model.predict`) e devolve a lista ordenada. A view, por fim, redesenha os produtos nessa ordem.
7. O usuário pode "comprar" (**Buy Now**) ou remover compras (clicando em uma compra passada). Isso atualiza o `sessionStorage`. O botão **Train Model** retreina o modelo com os dados atualizados, e o botão **Run Recommendation** recalcula as recomendações.

Um usuário fictício, **Josézin da Silva** (id 99, 30 anos, sem compras), é adicionado em [src/index.js](src/index.js). Como não tem compras, ele fica fora do treinamento, e as recomendações para ele dependem só da idade. É o caso do "cliente novo" (*cold start*, ou partida a frio).

### Como executar

```bash
cd modulo01/exemplo-01-ecommerce-recomendations
npm ci          # ou npm install (instala só o browser-sync)
npm start       # sobe o servidor em http://localhost:3000
```

> Observação: o [README.md](README.md) fala em `http://localhost:8080`, mas o script `start` usa `--port 3000`. Vale a porta **3000**.

É necessário ter acesso à internet, porque TensorFlow.js, tfjs-vis, Bootstrap e Bootstrap Icons são carregados por CDN.

---

## 2. Arquitetura e por que foi escolhida

### MVC (Model-View-Controller) com ES modules puros

| Camada | Pasta | Responsabilidade |
|---|---|---|
| *Model / Service* | [src/service/](src/service/) | Acesso aos dados (JSON via `fetch` e `sessionStorage`) |
| *View* | [src/view/](src/view/) | Manipulação do DOM (Document Object Model) e templates HTML |
| *Controller* | [src/controller/](src/controller/) | Liga views, services e eventos; não toca o DOM diretamente |
| Eventos | [src/events/](src/events/) | Barramento de eventos (`CustomEvent` no `document`) |
| Worker | [src/workers/](src/workers/) | Todo o ML (Machine Learning, aprendizado de máquina): pré-processamento, treino e predição |

**Por que MVC?** Separa a interface da lógica, como o próprio worker comenta: "há separação entre a parte visual e a lógica de treinamento/teste". Cada controller recebe suas dependências pelo construtor (injeção de dependência via `static init(deps)`), o que deixa claro quem depende de quem.

**Por que não usar framework nem bundler?** Não há justificativa escrita. Provavelmente é para manter o exemplo didático: o navegador carrega os arquivos diretamente com `type="module"`, sem etapa de build.

### Barramento de eventos

Os controllers não se chamam diretamente. Eles publicam e assinam eventos com nomes definidos em [src/events/constants.js](src/events/constants.js), usando a classe estática [src/events/events.js](src/events/events.js). Isso desacopla os componentes: o `ProductController` não precisa conhecer o `WorkerController`, por exemplo.

### Web Worker (multithreading)

Do comentário em [src/index.js](src/index.js): "Projeto rodará no navegador, com processamento massivo de CPU, usaremos Multithreading em JavaScript. Todo processo da rede neural ocorrerá em segundo plano e o processo principal do navegador vai ser responsável apenas por atualizar os dados." Treinar uma rede bloquearia a *main thread* e congelaria a tela, então o treino e a predição ficam no worker. A comunicação é feita só por `postMessage`:

- **UI → worker:** `{ action: 'train:model' | 'recommend', ... }`
- **worker → UI:** `{ type: 'progress:update' | 'training:log' | 'training:complete' | 'recommend', ... }`

O [WorkerController](src/controller/WorkerController.js) faz a ponte entre essas mensagens e os eventos da aplicação.

### O modelo de ML

**Formulação do problema:** classificação binária sobre o par (usuário, produto). Cada exemplo de entrada é `[vetorUsuário (14) | vetorProduto (14)]`, ou seja, **28 números**, e a saída é a probabilidade de compra.

**Por que 14 dimensões?** `dimensions = 2 + numCategories + numColors`, isto é, preço + idade + 4 categorias (eletrônicos, vestuário, calçados, acessórios) + 8 cores (preto, prata, azul, branco, vermelho, bege, cinza, marrom). Esses números vêm dos dados atuais e mudam se o catálogo mudar.

**Codificação de um produto** (`encodeProduct`):

| Posição | Feature | Transformação | Peso |
|---|---|---|---|
| 0 | preço | min-max (0 a 1) | × 0.2 |
| 1 | idade média de quem comprou o produto | min-max (0 a 1) | × 0.1 |
| 2–5 | categoria | one-hot | × 0.4 |
| 6–13 | cor | one-hot | × 0.3 |

**Codificação de um usuário** (`encodeUser`):
- **com compras:** a **média** dos vetores dos produtos que ele comprou. O usuário é representado como "o produto médio que ele compra";
- **sem compras:** `[0, idadeNormalizada × 0.1, 0, 0, ...]`, porque a idade é a única informação disponível.

**Camadas** (`configureNeuralNetAndTrain`):

| Camada | Unidades | Ativação | Por quê (segundo os comentários do código) |
|---|---|---|---|
| Dense (entrada) | 128 | ReLU | "muitos 'olhos' para detectar padrões"; recebe `inputShape: [28]` |
| Dense (oculta 1) | 64 | ReLU | "começa a comprimir informação" |
| Dense (oculta 2) | 32 | ReLU | "destilando as informações mais importantes" |
| Dense (saída) | 1 | Sigmoid | "retornar apenas uma pontuação de recomendação" entre 0 e 1 |

- **Dense** (camada densa ou totalmente conectada): cada neurônio recebe todas as saídas da camada anterior.
- **ReLU** (*Rectified Linear Unit*, unidade linear retificada): `max(0, x)`. Mantém só os sinais positivos e introduz a não-linearidade necessária para aprender padrões que não são retas.
- **Sigmoid** (função sigmoide): `1 / (1 + e^-x)`. Comprime qualquer número para o intervalo (0, 1), por isso a saída pode ser lida como probabilidade.
- O formato de funil (128 → 64 → 32 → 1) é uma escolha comum. O próprio código admite: "Especialistas em ML podem não aprovar. Foram adicionadas camadas para o modelo se adaptar mais". Para apenas 50 exemplos de treino, essa rede é grande e tende a **decorar** os dados (*overfitting*, ou sobreajuste).

**Compilação:**
- **Otimizador `adam(0.01)`**: Adam (*Adaptive Moment Estimation*, estimativa adaptativa de momentos) ajusta a taxa de aprendizado de cada peso automaticamente, o que o torna uma escolha padrão e robusta. A taxa de **0.01** é dez vezes maior que o padrão (0.001). Provavelmente foi escolhida para convergir rápido em um conjunto pequeno.
- **Loss `binaryCrossentropy`** (entropia cruzada binária): é a função de perda adequada quando a saída é sigmoide e o rótulo é 0 ou 1. Ela penaliza fortemente previsões confiantes e erradas.
- **Métrica `accuracy`** (acurácia): fração de acertos, considerando o limiar de 0.5. No TF.js, essa métrica aparece nos logs como `logs.acc`.

**Treino (`model.fit`):** `epochs: 100`, `batchSize: 32`, `shuffle: true` (detalhes na seção 6).

---

## 3. Pacotes utilizados

### Dependências do `package.json`

| Pacote | Versão | Para que serve | O que o projeto usa |
|---|---|---|---|
| `browser-sync` | `^3.0.4` (lock: 3.0.4) | Servidor estático de desenvolvimento com recarga automática do navegador | Só a CLI (Command Line Interface, interface de linha de comando), no script `start` |

### Bibliotecas carregadas por CDN (não aparecem no `package.json`)

| Biblioteca | Versão | Onde | Para que serve | O que o projeto usa |
|---|---|---|---|---|
| `@tensorflow/tfjs` | 4.22.0 | `import` no topo do [worker](src/workers/modelTrainingWorker.js) | Tensores e redes neurais no navegador | `tf.sequential`, `tf.layers.dense`, `tf.train.adam`, `model.compile/fit/predict`, `tf.tensor1d`, `tf.tensor2d`, `tf.oneHot`, `tf.concat1d`, `tf.stack`, `.mean`, `.reshape`, `.cast`, `.mul`, `tf.zeros`, `.dataSync` |
| `@tensorflow/tfjs-vis` | 1.5.1 | `<script>` em [index.html](index.html) | Painel lateral (*visor*) com gráficos de treino | `tfvis.visor().open()`, `tfvis.render.linechart` |
| `bootstrap` (CSS) | 5.3.0-alpha1 | `<link>` em [index.html](index.html) | Layout e estilos (grid, cards, botões) | Classes `row`, `col-md-*`, `card`, `btn`, `badge`, `spinner-border` |
| `bootstrap-icons` | 1.11.0 | `<link>` em [index.html](index.html) | Ícones | `bi-cpu`, `bi-chevron-down/up`, `bi-x-circle`, `bi-check-circle-fill` |

> O `tf.min.js` é um bundle UMD (*Universal Module Definition*, definição universal de módulo). Ao ser importado com `import "..."`, ele não exporta nada: apenas cria a variável global `tf` dentro do worker. Por isso o código usa `tf.` sem precisar importá-lo explicitamente.

### Dependências transitivas relevantes (do `package-lock.json`)

| Pacote | Versão | Papel no `browser-sync` |
|---|---|---|
| `connect` | 3.6.6 | Servidor HTTP (*middleware*) |
| `serve-static` | 1.16.2 | Serve os arquivos estáticos da pasta |
| `chokidar` | 3.6.0 | Observa alterações em arquivos (`-w` / `--files`) |
| `socket.io` | 4.8.1 | Canal entre o servidor e o navegador para disparar o *reload* |
| `browser-sync-client` / `browser-sync-ui` | 3.0.4 | Script injetado na página e a UI de controle (porta 3001 por padrão) |

---

## 4. Scripts e configuração

### `package.json`

| Campo | Valor | Explicação |
|---|---|---|
| `"type": "module"` | — | Os `.js` são tratados como ES modules pelo Node. No navegador, o que importa é o `type="module"` do `<script>` e do `new Worker(..., { type: "module" })` |
| `"main": "index.js"` | — | Herdado do `npm init`. Não existe `index.js` na raiz (o ponto de entrada real é `src/index.js`, carregado pelo HTML) |

**`npm start`**

```
browser-sync -w . --server --files 'index.html, data/*.json, js/*.js' --port 3000
```

| Parte | Significado |
|---|---|
| `browser-sync` | Executa a CLI instalada em `node_modules/.bin` |
| `-w` | Atalho de `--watch`: observa os arquivos servidos e recarrega o navegador quando algum muda |
| `.` | Diretório base (a raiz do projeto) |
| `--server` | Modo servidor estático, que serve a pasta atual (sem proxy para outro servidor) |
| `--files '...'` | Lista extra de padrões observados. `js/*.js` não corresponde a nenhuma pasta existente (o código está em `src/`); provavelmente é resquício de uma versão anterior. Na prática, quem cobre `src/` é o `-w` |
| `--port 3000` | Porta HTTP da aplicação. A UI do browser-sync usa a próxima porta (3001) |

**`npm test`**: placeholder padrão do npm. Imprime "Error: no test specified" e sai com código 1, porque o projeto não tem testes.

### Outros arquivos

- [.gitignore](.gitignore): o modelo padrão do GitHub para Node (ignora `node_modules/`, `.env*`, `dist`, caches etc.).
- Não há webpack, tsconfig, ESLint nem docker-compose.

---

## 5. Estrutura de pastas e arquivos

```
exemplo-01-ecommerce-recomendations/
├── index.html                 # Página única: layout, CDNs (Bootstrap, tfjs-vis) e <script type="module" src="src/index.js">
├── style.css                  # Estilos dos cards, compras passadas, destaque de compra nova
├── package.json               # Script start (browser-sync) e devDependency
├── package-lock.json          # Versões travadas
├── README.md                  # Descrição original (em inglês, parcialmente desatualizada)
├── refs.txt                   # Links de referência (TF.js, RL no browser, visualizações de redes neurais, banco vetorial)
├── demo.png                   # Captura de tela da aplicação
├── data/
│   ├── products.json          # 10 produtos: id, name, category, price, color
│   └── users.json             # 5 usuários (22 a 30 anos) com 12 compras no total
└── src/
    ├── index.js               # Ponto de entrada: instancia tudo, cria o worker e dispara o 1º treino
    ├── events/
    │   ├── constants.js       # Nomes dos eventos da UI (events) e das mensagens do worker (workerEvents)
    │   └── events.js          # Classe estática on*/dispatch* com CustomEvent no document
    ├── service/
    │   ├── UserService.js     # Usuários: carrega o JSON e faz o CRUD no sessionStorage
    │   └── ProductService.js  # Produtos: lê o JSON
    ├── controller/
    │   ├── WorkerController.js        # Ponte entre os eventos da app e o postMessage do worker
    │   ├── ModelTrainingController.js # Botões Train / Run Recommendation, progresso
    │   ├── ProductController.js       # Lista de produtos, compra, render das recomendações
    │   ├── UserController.js          # Seleção de usuário, adicionar/remover compra
    │   └── TFVisorController.js       # Liga os logs de treino aos gráficos
    ├── view/
    │   ├── View.js                    # Classe base: loadTemplate e replaceTemplate ({{chave}})
    │   ├── ModelTrainingView.js       # Botões de treino/recomendação e lista "All Users Purchase Data"
    │   ├── ProductView.js             # Grade de cards de produtos e botões Buy Now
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

#### Constantes globais

- `_globalCtx`: guarda o contexto do último treino (mínimos, máximos, índices e vetores dos produtos) para ser reutilizado em `recommend`. O comentário diz: "O ideal é que esteja em um BD de Vetores". BD = Banco de Dados.
- `_model`: a rede treinada (`null` até o primeiro treino terminar).
- `WEIGHTS = { category: 0.4, color: 0.3, price: 0.2, age: 0.1 }`: pesos que **multiplicam** cada grupo de features antes de entrar na rede. Somam 1.0 e expressam uma hierarquia de importância definida à mão: "categoria item mais importante, depois preço, depois idade" (a cor fica em segundo lugar nos números). Como o vetor do usuário é comparado com o do produto, aumentar o peso de uma feature faz a semelhança nela "pesar mais" nos dados de entrada.

#### `trainModel({ users })`
Orquestra o treino. É chamada quando chega a mensagem `train:model`.
- **Parâmetro:** `users`, o array de usuários com `purchases`.
- **Passos:** envia o progresso 1 → busca `/data/products.json` → `makeContext` → pré-calcula `productVectors` (nome, metadados e vetor de cada produto) → salva em `_globalCtx` → `createTrainingData` → `configureNeuralNetAndTrain` → guarda em `_model`.
- **Valores fixos:**
  - `progress: 1` no início e `progress: 100` no fim. Não há progresso intermediário real; o valor 100 é o que a view usa para reabilitar o botão.
  - `setTimeout(..., 1000)`: espera 1 segundo antes de avisar o fim do treino. Provavelmente serve só para dar tempo de os gráficos e o spinner aparecerem (efeito visual).
- **Retorno:** nenhum. Comunica-se por `postMessage`.

#### `configureNeuralNetAndTrain(trainData)`
Cria, compila e treina a rede (as camadas estão detalhadas na seção 2).
- **Parâmetro:** `trainData = { xs, ys, inputDimension }`.
- **Retorno:** `Promise<tf.Sequential>`, o modelo treinado.
- **Valores fixos:**
  - `units: 128 / 64 / 32 / 1`: funil que vai comprimindo a informação. O 1 final é porque só existe uma saída (a pontuação).
  - `adam(0.01)`: taxa de aprendizado alta para convergir rápido em poucos dados.
  - `epochs: 100`: número de passagens completas pelo conjunto de treino. Com 50 exemplos, isso é rápido; provavelmente foi escolhido para que as curvas de acurácia e perda fiquem visíveis nos gráficos.
  - `batchSize: 32`: quantos exemplos são processados antes de cada atualização dos pesos. Com 50 exemplos, isso dá 2 lotes por época (32 + 18). O valor 32 é o padrão mais comum do TF.js e do Keras.
  - `shuffle: true`: embaralha os exemplos a cada época, para a rede não aprender a ordem dos dados.
  - `callbacks.onEpochEnd`: a cada época, envia `{ type: 'training:log', epoch, loss, accuracy: logs.acc }` para desenhar os gráficos.

#### `recommend(user, ctx)`
Gera as recomendações de um usuário.
- **Parâmetros:** `user` (objeto com `age` e `purchases`). `ctx` é recebido, mas **não é usado**: a função lê `_globalCtx` diretamente.
- **Passos:** se ainda não existe modelo, sai → `encodeUser` → para cada produto, monta `[...userVector, ...productVector]` (28 números) → `tf.tensor2d` com formato `[10, 28]` → `_model.predict` → `dataSync()` gera as pontuações → junta cada pontuação ao seu produto → ordena de forma decrescente por `score` → `postMessage({ type: 'recommend', user, recommendations })`.
- **Retorno:** nenhum (a resposta vai por mensagem).
- O comentário do código descreve como isso escalaria: guardar os vetores em um banco vetorial (Postgres/pgvector, Neo4j, Pinecone, ChromaDB), buscar os "200 produtos mais próximos" do vetor do usuário e rodar `predict` só neles. O número 200 é apenas ilustrativo.

#### `createTrainingData(context)`
Monta o conjunto de treino.
- **Parâmetro:** `context`, o retorno de `makeContext`.
- **Lógica:** para cada usuário **com compras** (o filtro exclui quem não comprou nada) e para cada produto, cria uma entrada `[userVector | productVector]` com o rótulo "o usuário comprou este produto?". Com 5 usuários × 10 produtos, são 50 exemplos, dos quais 12 são positivos.
- **Retorno:** `{ xs: tensor2d[50, 28], ys: tensor2d[50, 1], inputDimension: 28 }`. Aqui, `context.dimensions * 2` corresponde ao vetor do usuário mais o vetor do produto.
- **Ponto de atenção:** `user.purchases.some(p => p.name === product.name ? 1 : 0)` devolve `true`/`false`, e não `1`/`0`. O ternário fica dentro do callback, e o `some` converte o resultado em booleano. O TF.js converte booleanos em números ao combinar tipos, então o treino funciona, mas o mais claro seria `some(...) ? 1 : 0`.

#### `makeContext(products, users)`
Calcula tudo de que a normalização precisa.
- **Retorno:** `{ products, users, colorsIndex, categoriesIndex, productAvgAgeNorm, minAge, maxAge, minPrice, maxPrice, numCategories, numColors, dimensions }`.
- `colorsIndex` / `categoriesIndex`: mapeiam nome → posição (por exemplo, `{ preto: 0, prata: 1, ... }`) para uso no one-hot. O `new Set` remove repetições.
- `productAvgAgeNorm`: para cada produto, a **idade média de quem o comprou**, normalizada. Se ninguém comprou, usa `midAge = (minAge + maxAge) / 2`, um valor neutro (o meio da faixa) para não puxar o produto para "jovem" nem para "velho".
- `dimensions: 2 + categorias + cores`: o número 2 corresponde às posições de preço e idade.

#### `encodeProduct(product, context)`
Transforma um produto em um tensor 1D de 14 posições (veja a tabela da seção 2).
- `cProductAvgAgeNorm ?? 0.5`: se o produto não estiver no mapa, usa 0.5 (o meio da escala de 0 a 1), o mesmo raciocínio neutro do `midAge`.
- **Retorno:** `tf.Tensor1D`, resultado de `tf.concat1d([price, age, category, color])`.

#### `encodeUser(user, context)`
Transforma um usuário em um tensor `[1, 14]`.
- **Com compras:** `tf.stack(compras codificadas).mean(0)`. A operação `stack` empilha os vetores em uma matriz (uma linha por compra), e `mean(0)` tira a média por coluna. Na posição "idade" entra a média das idades médias dos produtos comprados, e não a idade do próprio usuário.
- **Sem compras:** zeros em tudo, exceto a idade normalizada × 0.1. Esse é o tratamento do *cold start*: a rede só consegue comparar a idade com a "idade média de quem compra cada produto".
- `reshape([1, dimensions])`: dá o formato de "1 linha" esperado pelas operações seguintes.
- **Observação:** em [data/users.json](data/users.json), a compra "Camiseta Estampada" da Camila tem a cor `vermelho`, enquanto o catálogo diz `branco`. Como `encodeUser` codifica os dados da compra (e não os do catálogo), o vetor dela usa vermelho.

#### `normalize(value, min, max)`
Normalização **min-max**: `(value - min) / (max - min || 1)`. Leva qualquer valor para o intervalo 0 a 1, para que nenhuma feature domine as outras só por ter números maiores. O `|| 1` evita divisão por zero quando todos os valores são iguais. Exemplo do comentário: preço 129.99, com mínimo 39.99 e máximo 199.99, vira 0.56.

#### `oneHotWeighed(index, length, weight)`
`tf.oneHot(index, length).cast("float32").mul(weight)`. **One-hot** ("um ativo") é um vetor de zeros com um único 1 na posição da categoria. O `cast("float32")` é necessário porque `oneHot` gera inteiros (`int32`), e `mul(weight)` aplica o peso (por exemplo, 0.4 para a categoria).

#### `handlers` e `self.onmessage`
Tabela de despacho: `{ 'train:model': trainModel, 'recommend': d => recommend(d.user, _globalCtx) }`. O `onmessage` separa `action` do resto dos dados e chama o handler correspondente. Ações desconhecidas são ignoradas.

---

### 6.2 [src/controller/WorkerController.js](src/controller/WorkerController.js)

- **`setupCallbacks()`**: a ponte entre a UI e o worker.
  - `onTrainModel` → zera `#alreadyTrained` e chama `triggerTrain`.
  - `onTrainingComplete` → marca `#alreadyTrained = true`.
  - `onRecommend` → só repassa o pedido se o modelo já estiver treinado, o que evita chamar `predict` sem modelo.
  - `worker.onmessage` → converte `progress:update`, `training:complete`, `tfvis:data`, `training:log` e `recommend` nos eventos `dispatch*` correspondentes. Os tipos listados em `eventsToIgnoreLogs` não são impressos no console, para não poluí-lo (seriam 100 logs por treino).
- **`triggerTrain(users)`**: `postMessage({ action: 'train:model', users })`.
- **`triggerRecommend(user)`**: `postMessage({ action: 'recommend', user })`.
- **`static init(deps)` / `init()`**: fábrica e inicialização (o mesmo padrão em todos os controllers).

### 6.3 [src/controller/ModelTrainingController.js](src/controller/ModelTrainingController.js) (classe `ModelController`)

- **`handleTrainModel()`**: lê os usuários atuais do `sessionStorage` (já com as compras adicionadas ou removidas) e dispara `training:train`.
- **`handleRunRecommendation()`**: busca a versão atualizada do usuário selecionado e dispara `recommend`.
- **`setupCallbacks()`**: registra os cliques dos botões. Habilita **Run Recommendation** somente quando há um usuário selecionado **e** o modelo já foi treinado (os dois flags `#currentUser` e `#alreadyTrained`). Também escuta `users:updated` e `model:progress-update`.
- **`handleTrainingProgressUpdate(progress)`**: repassa o progresso para a view.
- **`refreshUsersPurchaseData({ users })`**: redesenha a lista "All Users Purchase Data".

### 6.4 [src/controller/ProductController.js](src/controller/ProductController.js)

- **`init()`**: carrega os produtos e os desenha com os botões desabilitados (`render(products, true)`), já que nenhum usuário está selecionado no início.
- **`setupEventListeners()`**: ao selecionar um usuário, guarda-o, habilita os botões **e já dispara `recommend` automaticamente**, de modo que a lista se reordena sem clicar em **Run Recommendation** (se o modelo estiver treinado). Em `recommendations:ready`, redesenha a lista na ordem recebida.
- **`handleBuyProduct(product)`**: dispara `purchase:added` com o usuário atual e o produto.
- **`setupCallbacks()`**: registra o callback de compra na view.

### 6.5 [src/controller/UserController.js](src/controller/UserController.js)

- **`renderUsers(nonTrainedUser)`**: recarrega `users.json` (o que reinicia o `sessionStorage`), insere o usuário sem compras no início, preenche o `<select>`, registra os callbacks e dispara `users:updated`.
- **`handlePurchaseAdded({ user, product })`**: adiciona a compra ao usuário, persiste, insere o item na tela e dispara `users:updated`.
- **`handlePurchaseRemove({ userId, product })`**: remove a primeira compra com o mesmo `id`, persiste e dispara `users:updated`.
- **`handleUserSelect(userId)`**: busca o usuário, dispara `user:selected` e mostra os detalhes.
- **`displayUserDetails(user)`**: preenche a idade e as compras passadas.
- **`setupCallbacks()` / `setupPurchaseObserver()` / `getSelectedUserId()`**: ligações com a view e utilitários.
- **Valor fixo (em [src/index.js](src/index.js)):** `id: 99` para o Josézin, provavelmente um número alto o bastante para não colidir com os ids 1 a 5 do JSON, e `age: 30`.

### 6.6 [src/controller/TFVisorController.js](src/controller/TFVisorController.js)

- **`setupCallbacks()`**: ao iniciar um treino, limpa os gráficos (`resetDashboard`); a cada log de época, chama `handleTrainingLog`.

### 6.7 [src/service/UserService.js](src/service/UserService.js)

Persistência no **`sessionStorage`** sob a chave `'ew-academy-users'`. O prefixo "ew" provavelmente são as iniciais do autor do curso. O `sessionStorage` dura enquanto a aba estiver aberta, então as compras simuladas não se misturam entre sessões.

- **`getDefaultUsers()`**: `fetch('./data/users.json')`, grava no storage e retorna os usuários.
- **`getUsers()`**: lê do storage.
- **`getUserById(id)`**: faz `find` por `id`.
- **`updateUser(user)`**: faz *merge* do usuário no índice encontrado e grava.
- **`addUser(user)`**: insere no início da lista.
- **`#getStorage()` / `#setStorage(data)`**: `JSON.parse` e `JSON.stringify` (métodos privados, por causa do `#`).

### 6.8 [src/service/ProductService.js](src/service/ProductService.js)

- **`getProducts()`**: `fetch('./data/products.json')`.
- **`getProductById(id)`** e **`getProductsByIds(ids)`**: filtros auxiliares. **Não são usados** no código atual.

### 6.9 Views (utilitários de DOM)

**[src/view/TFVisorView.js](src/view/TFVisorView.js)**
- **constructor**: `tfvis.visor().open()` abre o painel lateral de gráficos assim que a página carrega.
- **`handleTrainingLog({ epoch, loss, accuracy })`**: acumula os pontos e redesenha dois gráficos de linha na aba "Treinamento". Valores fixos: `width: '49%'`, para os dois gráficos caberem lado a lado com uma pequena folga, e `height: 300` px.
- **`resetDashboard()`**: zera os arrays.
- **`renderData(data)`**: guarda pesos, catálogo e usuários, mas **não é chamada** por ninguém (resquício).

**[src/view/ModelTrainingView.js](src/view/ModelTrainingView.js) (`ModelView`)**
- **`updateTrainingProgress(progress)`**: desabilita o botão e mostra um spinner com "Training..."; quando `progress === 100`, reabilita o botão e troca o texto para "Train Recommendation Model".
- **`enableRecommendButton()`**: habilita **Run Recommendation**.
- **`renderAllUsersPurchases(users)`**: cria um *badge* por compra de cada usuário.
- **`attachEventListeners()`**: cliques nos botões e abertura ou fechamento da lista (alternando as setas `bi-chevron-down/up`). A altura máxima de 400px da lista está definida no HTML.
- **`registerTrainModelCallback` / `registerRunRecommendationCallback`**: guardam os callbacks.

**[src/view/ProductView.js](src/view/ProductView.js)**
- **`render(products, disableButtons = true)`**: preenche o template de cada card e reatribui os listeners. Se o template ainda não tiver carregado, não faz nada.
- **`attachBuyButtonListeners()`**: no clique, mostra "Added" por **500 ms** (meio segundo, tempo suficiente para o feedback visual) e chama o callback de compra.
- **`setButtonsState(disabled)`** / **`onUserSelected(user)`**: habilitam ou desabilitam os botões **Buy Now**.
- **`init()`**: carrega `product-card.html`.

**[src/view/UserView.js](src/view/UserView.js)**
- **`renderUserOptions(users)`**: acrescenta os `<option>` ao `<select>`.
- **`renderUserDetails(user)`**: mostra a idade.
- **`renderPastPurchases(list)`**: mostra as compras passadas ou "No past purchases found.".
- **`addPastPurchase(product)`**: insere a compra no topo com a classe `past-purchase-highlight` durante **1000 ms**.
- **`attachPurchaseClickHandlers()`**: no clique, chama o callback de remoção, aplica um *fade* de 0.5 s e remove o elemento depois de **500 ms**, o mesmo tempo da transição CSS.
- **`attachUserSelectListener()`**: converte o valor do `<select>` em `Number`, ou limpa a tela se o valor estiver vazio.
- **`getSelectedUserId()`**: retorna o id selecionado ou `null`.

**[src/view/View.js](src/view/View.js)**: classe base.
- **`loadTemplate(path)`**: busca o HTML com `fetch` e devolve o texto.
- **`replaceTemplate(template, data)`**: troca cada `{{chave}}` pelo valor correspondente, usando `RegExp` com a flag `g` (*global*, que substitui todas as ocorrências).

### 6.10 [src/events/events.js](src/events/events.js) e [src/events/constants.js](src/events/constants.js)

- **Pares `onX(callback)` / `dispatchX(data)`**: `document.addEventListener` e `document.dispatchEvent(new CustomEvent(nome, { detail }))`. O payload sempre viaja em `event.detail`.
- **`constants.js`**: `events` (eventos da UI, no formato `domínio:ação`) e `workerEvents` (mensagens trocadas com o worker).
- **Pontos de atenção:**
  - `onTFVisLogs`, `dispatchTFVisLogs`, `onTFVisorData` e `dispatchTFVisorData` usam `events.tfvisLogs` e `events.tfvisData`, chaves que **não existem** em `events`. O nome do evento vira a string `"undefined"`. Funciona por coincidência, porque quem dispara e quem escuta usam o mesmo nome, mas os dois eventos compartilham esse nome.
  - `onProgressUpdate` está declarado duas vezes (a segunda definição sobrescreve a primeira, que é idêntica).
  - O worker nunca envia `tfvis:data`, e ninguém escuta `onTFVisorData`.

### 6.11 [src/index.js](src/index.js): composição

Não declara funções, mas é o *composition root*, o ponto onde todas as peças são montadas. Ele instancia os services e as views, cria o worker com `new Worker("/src/workers/modelTrainingWorker.js", { type: "module" })` (o `type: "module"` é o que permite usar `import` dentro do worker), conecta o `WorkerController`, **dispara o primeiro treino** com os usuários padrão e inicializa os demais controllers. Usa *top-level await* (`await userService.getDefaultUsers()`), que é permitido porque o script é um módulo.
