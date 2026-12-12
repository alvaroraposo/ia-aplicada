# Módulo 01 — Aula 3: Sistema de Recomendação de Produtos com TensorFlow.js, Web Workers e Bancos de Dados Vetoriais

*Transcrição Estruturada e Revisada das Aulas 010301 a 010307*

> **Como ler este documento.**
>
> - O texto de cada aula é o resumo do arquivo [transcricao-aulas-modulo1-03.docx](transcricao-aulas-modulo1-03.docx), completo e na ordem em que o professor apresentou o conteúdo. Os trechos <u>sublinhados</u> são os destaques do original.
> - Os blocos **📁 No código** foram montados a partir da análise do projeto ([EXEMPLO.MD](../EXEMPLO.MD)) e da leitura do código atual. Eles mostram onde e como cada conceito aparece no `exemplo-01-ecommerce-recomendations`, com links para as linhas exatas.
> - O código do projeto é a **versão final**, depois de todas as videoaulas. Ele foi construído aos poucos (os comentários "Videoaula 03", "Videoaula 04"... em [src/index.js](../src/index.js#L48-L63) e no [worker](../src/workers/modelTrainingWorker.js#L26-L56) marcam cada etapa), e o resumo às vezes descreve um estado intermediário, uma alternativa citada em aula ou uma simplificação do professor. Por isso há dois marcadores:
>   - **🔄 Na versão final do código** — evolução natural durante a aula: o que foi mostrado, como ficou no final e, quando ajuda, como reproduzir o que foi visto;
>   - **⚠️** — problema real no estado final (bug, comentário que contradiz o código, dado incoerente, configuração que não funciona) ou erro factual do resumo.

---

## Aula 010301: Template do Projeto de Recomendação com TensorFlow.js e Multi-Threading em JavaScript

### Seção 1: Arquitetura em Segundo Plano com Web Workers (Multi-Threading)

A construção de sistemas de recomendação baseados em redes neurais exige o processamento intensivo de matrizes e tensores no cliente. Para evitar o travamento da interface do usuário (UI) durante as etapas de treinamento e inferência pesada no navegador, a aplicação adota a arquitetura de **Multi-Threading em JavaScript via Web Workers**. Todo o processamento matemático e o ciclo de <u>treino da rede neural são isolados em uma thread secundária de segundo plano</u> (background thread), enquanto a <u>thread principal cuida estritamente da renderização e interatividade da tela</u>.

> **📁 No código.** O comentário de abertura de [src/index.js:16-19](../src/index.js#L16-L19) diz o mesmo: "Projeto rodará no navegador, com processamento massivo de CPU, usaremos Multithreading em JavaScript. Todo processo da rede neural ocorrerá em segundo plano e o processo principal do navegador vai ser responsável apenas por atualizar os dados."
>
> - **Thread secundária:** [src/workers/modelTrainingWorker.js](../src/workers/modelTrainingWorker.js) concentra **todo** o ML (*Machine Learning*, aprendizado de máquina): pré-processamento, treino e predição. Treinar a rede na *main thread* congelaria a tela.
> - **Thread principal:** o restante de `src/`, organizado em **MVC** (*Model-View-Controller*) com ES modules puros, sem framework nem bundler:
>
> | Camada | Pasta | Responsabilidade |
> |---|---|---|
> | *Model / Service* | [src/service/](../src/service/) | Acesso aos dados (JSON via `fetch` e `sessionStorage`) |
> | *View* | [src/view/](../src/view/) | Manipulação do DOM (*Document Object Model*) e templates HTML |
> | *Controller* | [src/controller/](../src/controller/) | Liga views, services e eventos; não toca o DOM diretamente |
> | Eventos | [src/events/](../src/events/) | Barramento de eventos (`CustomEvent` no `document`) |
> | Worker | [src/workers/](../src/workers/) | Todo o ML |
>
> **Por que MVC?** Separa a interface da lógica, como o próprio worker comenta: "há separação entre a parte visual e a lógica de treinamento/teste" ([modelTrainingWorker.js:6](../src/workers/modelTrainingWorker.js#L6)). Cada controller recebe suas dependências pelo construtor (`static init(deps)`, injeção de dependência), o que deixa explícito quem depende de quem. Não há justificativa escrita para a ausência de framework; provavelmente é didática: o navegador carrega os arquivos diretamente com `type="module"`, sem etapa de build.

### Seção 2: Proposta do Sistema de Recomendação de Produtos

O objetivo prático do projeto é <u>analisar uma base histórica de compras de clientes e reordenar dinamicamente o catálogo de produtos, exibindo no topo os itens com maior probabilidade de conversão para cada usuário</u>. Quando a requisição é feita por um cliente novo sem histórico prévio (cenário de **Cold Start**, como o usuário Zezinho), a rede neural utiliza os <u>atributos demográficos</u> e o perfil do comprador para correlacioná-lo com padrões de consumo de clientes similares.

> **📁 No código.** O objetivo está escrito em [src/index.js:21-25](../src/index.js#L21-L25), seguido do aviso "Quanto mais compras e clientes, mais preciso o modelo será" ([linhas 27-28](../src/index.js#L27-L28)). O cliente novo é criado em [src/index.js:113-118](../src/index.js#L113-L118):
>
> ```js
> userController.renderUsers({ id: 99, name: "Josézin da Silva", age: 30, purchases: [] });
> ```
>
> - **Cold start** ("partida a frio"): o cliente não tem histórico, então o sistema não sabe do que ele gosta.
> - O `id: 99` provavelmente foi escolhido por ser alto o bastante para não colidir com os ids 1 a 5 de [data/users.json](../data/users.json).
> - Como não tem compras, ele **fica fora do treino** ("Jozézin da Silva é um usuário vazio - não participa do treinamento", [linha 38](../src/index.js#L38)). O único "atributo demográfico" que o projeto usa é a **idade**: as recomendações dele dependem só disso (veja a Aula 010306).
>
> **🔄 Na versão final do código.** O resumo chama o cliente novo de "Zezinho"; no código ele se chama **Josézin da Silva** (o comentário da linha 38 escreve "Jozézin"). É o mesmo personagem.

### Seção 3: Estrutura do Template Inicial e Autonomia no Navegador

O projeto é estruturado como uma aplicação frontend pura, sem dependências de servidores backend ou pastas Node.js no cliente final. A interface gráfica exibe a listagem de clientes (como Ana Lima e Bruno), seus históricos de compras ativos e o catálogo completo de produtos. A adição ou remoção de compras na interface atualiza o estado em memória e dispara mensagens assíncronas para o Web Worker, reordenando as recomendações em tempo real.

> **📁 No código — como executar.**
>
> ```bash
> cd modulo01/exemplo-01-ecommerce-recomendations
> npm ci          # restaura os pacotes (ou npm install); instala só o browser-sync
> npm start       # sobe o servidor em http://localhost:3000
> ```
>
> O `npm ci` aparece no próprio comentário de [src/index.js:30](../src/index.js#L30). O Node só é usado **no desenvolvimento**, para servir os arquivos. O script `start` do [package.json:8](../package.json#L8) é:
>
> ```
> browser-sync -w . --server --files 'index.html, data/*.json, js/*.js' --port 3000
> ```
>
> | Parte | Significado |
> |---|---|
> | `browser-sync` | Executa a CLI (*Command Line Interface*) instalada em `node_modules/.bin` |
> | `-w` | Atalho de `--watch`: observa os arquivos servidos e recarrega o navegador quando algum muda ("BrowserSync - atualização automática de navegador", [worker:5](../src/workers/modelTrainingWorker.js#L5)) |
> | `.` | Diretório base (a raiz do projeto) |
> | `--server` | Servidor estático da pasta atual (sem proxy para outro servidor) |
> | `--files '...'` | Padrões extras observados |
> | `--port 3000` | Porta da aplicação; a UI de controle do browser-sync fica na próxima (3001) |
>
> `npm test` é o placeholder padrão do npm: imprime "Error: no test specified" e sai com código 1, porque o projeto não tem testes. Também não há webpack, tsconfig, ESLint nem docker-compose; o [.gitignore](../.gitignore) é o modelo padrão do GitHub para Node.
>
> É preciso ter internet: TensorFlow.js, tfjs-vis, Bootstrap e Bootstrap Icons vêm por **CDN** (*Content Delivery Network*, rede de distribuição de conteúdo).
>
> **⚠️ Detalhes da configuração.**
> - O [README.md:26](../README.md#L26) manda abrir `http://localhost:8080`, mas o script usa `--port 3000`. Vale a **3000**. O README (em inglês) também lista as pastas sem o prefixo `src/` e ainda trata o TensorFlow.js como "melhoria futura"; está desatualizado.
> - O padrão `js/*.js` do `--files` não corresponde a nenhuma pasta (o código está em `src/`). Provavelmente é resquício de uma versão anterior; na prática, quem cobre `src/` é o `-w`.
> - `"main": "index.js"` ([package.json:5](../package.json#L5)) foi herdado do `npm init`: não existe `index.js` na raiz. O ponto de entrada real é `src/index.js`, carregado por [index.html:87](../index.html#L87). Já o `"type": "module"` ([linha 6](../package.json#L6)) só vale para o Node; no navegador o que importa é o `type="module"` do `<script>` e do `new Worker`.
>
> **Pacotes.** O único pacote do `package.json` é o `browser-sync` (`^3.0.4`, travado em 3.0.4 no lock), usado só pela linha de comando. O resto vem por CDN e **não** aparece no `package.json`:
>
> | Biblioteca | Versão | Onde | Para que serve | O que o projeto usa |
> |---|---|---|---|---|
> | `@tensorflow/tfjs` | 4.22.0 | `import` na [linha 1 do worker](../src/workers/modelTrainingWorker.js#L1) | Tensores e redes neurais no navegador | `tf.sequential`, `tf.layers.dense`, `tf.train.adam`, `compile/fit/predict`, `tf.tensor1d/2d`, `tf.oneHot`, `tf.concat1d`, `tf.stack`, `.mean`, `.reshape`, `.cast`, `.mul`, `tf.zeros`, `.dataSync` |
> | `@tensorflow/tfjs-vis` | 1.5.1 | [index.html:86](../index.html#L86) | Painel lateral (*visor*) com os gráficos de treino | `tfvis.visor().open()`, `tfvis.render.linechart` |
> | `bootstrap` (CSS) | 5.3.0-alpha1 | [index.html:8](../index.html#L8) | Layout e estilos | `row`, `col-md-*`, `card`, `btn`, `badge`, `spinner-border` |
> | `bootstrap-icons` | 1.11.0 | [index.html:9](../index.html#L9) | Ícones | `bi-cpu`, `bi-chevron-down/up`, `bi-x-circle`, `bi-check-circle-fill` |
>
> O `tf.min.js` é um bundle **UMD** (*Universal Module Definition*, definição universal de módulo): importado com `import "..."`, ele não exporta nada, apenas cria a variável global `tf` dentro do worker. Por isso o código usa `tf.` sem importá-lo por nome. Do lado do `browser-sync`, as dependências transitivas que importam são `connect` 3.6.6 e `serve-static` 1.16.2 (servidor HTTP e arquivos estáticos), `chokidar` 3.6.0 (observa arquivos), `socket.io` 4.8.1 (avisa o navegador para recarregar) e `browser-sync-client`/`browser-sync-ui` 3.0.4 (script injetado na página e UI de controle).
>
> **Estrutura de pastas:**
>
> ```
> exemplo-01-ecommerce-recomendations/
> ├── index.html            # Página única: layout, CDNs (Bootstrap, tfjs-vis) e <script type="module" src="src/index.js">
> ├── style.css             # Estilos dos cards, compras passadas, destaque de compra nova
> ├── package.json          # Script start (browser-sync) e devDependency
> ├── package-lock.json     # Versões travadas
> ├── README.md             # Descrição original (em inglês, parcialmente desatualizada)
> ├── refs.txt              # Links de referência (TF.js, RL no browser, visualizações de redes, banco vetorial)
> ├── demo.png              # Captura de tela da aplicação
> ├── EXEMPLO.MD            # Análise do código
> ├── aula/                 # Este documento e o docx da aula
> ├── data/
> │   ├── products.json     # 10 produtos: id, name, category, price, color
> │   └── users.json        # 5 usuários (22 a 30 anos) com 12 compras no total
> └── src/
>     ├── index.js          # Ponto de entrada: instancia tudo, cria o worker e dispara o 1º treino
>     ├── events/
>     │   ├── constants.js  # Nomes dos eventos da UI (events) e das mensagens do worker (workerEvents)
>     │   └── events.js     # Classe estática on*/dispatch* com CustomEvent no document
>     ├── service/
>     │   ├── UserService.js     # Usuários: carrega o JSON e faz o CRUD no sessionStorage
>     │   └── ProductService.js  # Produtos: lê o JSON
>     ├── controller/
>     │   ├── WorkerController.js        # Ponte entre os eventos da app e o postMessage do worker
>     │   ├── ModelTrainingController.js # Botões Train / Run Recommendation, progresso
>     │   ├── ProductController.js       # Lista de produtos, compra, render das recomendações
>     │   ├── UserController.js          # Seleção de usuário, adicionar/remover compra
>     │   └── TFVisorController.js       # Liga os logs de treino aos gráficos
>     ├── view/
>     │   ├── View.js                    # Classe base: loadTemplate e replaceTemplate ({{chave}})
>     │   ├── ModelTrainingView.js       # Botões de treino/recomendação e lista "All Users Purchase Data"
>     │   ├── ProductView.js             # Grade de cards de produtos e botões Buy Now
>     │   ├── UserView.js                # <select> de usuários, idade e compras passadas
>     │   ├── TFVisorView.js             # Gráficos de acurácia e perda no tfjs-vis
>     │   └── templates/                 # product-card.html e past-purchase.html
>     └── workers/
>         └── modelTrainingWorker.js     # Todo o ML: contexto, codificação, treino e recomendação
> ```
>
> **Os clientes da tela** vêm de [data/users.json](../data/users.json):
>
> | Cliente | Idade | Compras |
> |---|---|---|
> | Ana Lima | 25 | Fones de Ouvido Sem Fio, Relógio Inteligente |
> | Bruno Ferreira | 27 | Fones de Ouvido Sem Fio, Caixa de Som Bluetooth |
> | Camila Souza | 30 | Camiseta Estampada, Calça Jeans Slim |
> | Diego Almeida | 22 | Relógio Inteligente, Caixa de Som Bluetooth, Tênis Esportivo |
> | Eduarda Nunes | 28 | Fones de Ouvido Sem Fio, Tênis Esportivo, Calça Jeans Slim |
>
> **O "estado em memória"** é o `sessionStorage`, sob a chave `'ew-academy-users'` ([UserService.js:2](../src/service/UserService.js#L2); o prefixo "ew" provavelmente são as iniciais do autor do curso). Ele dura enquanto a aba estiver aberta, então as compras simuladas não se misturam entre sessões. O `UserService` faz o CRUD: `getDefaultUsers()` busca o JSON e grava no storage ([linhas 4-10](../src/service/UserService.js#L4-L10)), `getUsers`, `getUserById`, `updateUser` (faz *merge*) e `addUser` (insere no início), com `#getStorage`/`#setStorage` privados.
>
> Na tela, **Buy Now** chama `handlePurchaseAdded` e clicar numa compra passada chama `handlePurchaseRemove` ([UserController.js:54-78](../src/controller/UserController.js#L54-L78)). Os dois gravam no storage e disparam `users:updated`, que redesenha a lista "All Users Purchase Data". Detalhes visuais das views: o botão mostra "Added" por 500 ms ([ProductView.js:70-74](../src/view/ProductView.js#L70-L74)); a compra nova fica destacada por 1000 ms ([UserView.js:78-80](../src/view/UserView.js#L78-L80)); a removida some com um *fade* de 0,5 s ([UserView.js:116-126](../src/view/UserView.js#L116-L126)). Os cards vêm de templates HTML preenchidos por `replaceTemplate`, que troca cada `{{chave}}` com uma `RegExp` de flag `g` (*global*) ([View.js:11-17](../src/view/View.js#L11-L17)).
>
> **🔄 Na versão final do código.** Adicionar ou remover uma compra atualiza o storage, mas **não** manda mensagem ao worker nem reordena a lista sozinho. Isso foi separado em dois botões: **Train Model** retreina com os dados atualizados ([ModelTrainingController.js:57-61](../src/controller/ModelTrainingController.js#L57-L61)) e **Run Recommendation** recalcula a ordem para o usuário selecionado ([ModelTrainingController.js:66-70](../src/controller/ModelTrainingController.js#L66-L70)). A reordenação automática só acontece ao **trocar de usuário** no `<select>` (veja a Aula 010306).

---

## Aula 010302: Ponderação de Categorias, Carregamento do Catálogo e Estrutura do Worker Controller

### Seção 1: Atribuição de Pesos a Categorias de Produtos

Sistemas de recomendação profissionais incorporam pesos estratégicos para categorias de produtos. Se um cliente adquire uma camiseta ou sapato, o sistema atribui maior peso à categoria correspondente (Vestuário ou Calçados), garantindo que produtos relacionados ou complementares ganhem prioridade na ordenação final. Essa técnica de ponderação permite customizar recomendações para e-commerce, plataformas de streaming de filmes e sistemas de sugestão de livros.

> **📁 No código** ([modelTrainingWorker.js:62-67](../src/workers/modelTrainingWorker.js#L62-L67)):
>
> ```js
> const WEIGHTS = { category: 0.4, color: 0.3, price: 0.2, age: 0.1 };
> ```
>
> Os pesos **multiplicam cada grupo de características** antes de entrar na rede ("sistemas de recomendação utilizam pesos para definir importância de categorias", [linha 9](../src/workers/modelTrainingWorker.js#L9)). Eles somam 1.0 e expressam uma hierarquia de importância definida à mão. Como o vetor do usuário é comparado ao vetor do produto, um peso maior faz a semelhança naquele grupo "pesar mais" nos dados de entrada.
>
> **🔄 Na versão final do código.** O peso de 0.4 vale para **todas** as categorias (não há um peso maior para Vestuário ou Calçados especificamente). O efeito descrito na aula, de quem compra camiseta receber mais Vestuário, vem da combinação desse peso com a forma como o cliente é representado: ele vira a **média dos produtos que comprou** (`encodeUser`, Aula 010304). Quem compra camiseta tem um vetor "puxado" para Vestuário, e os produtos dessa categoria ficam mais parecidos com ele.
>
> **Para experimentar:** troque os valores de `WEIGHTS` (por exemplo, `category: 0.7, color: 0.1`), recarregue a página e compare a ordem dos produtos de um mesmo usuário. O próprio worker sugere pensar no que mudaria com uma categoria de "estado" ou num catálogo de filmes ([modelTrainingWorker.js:47-51](../src/workers/modelTrainingWorker.js#L47-L51)).
>
> **⚠️ Comentário × código.** O comentário de [linha 150](../src/workers/modelTrainingWorker.js#L150) diz "categoria item mais importante, depois preço, depois idade" e não menciona a cor. Nos números, a **cor** (0.3) vem em segundo lugar, à frente do preço (0.2).

### Seção 2: Comunicação por Mensagens no Web Worker (Worker Controller)

A integração entre a interface e o worker ocorre por meio de um barramento de eventos assíncronos. Na **index.js**, o worker é instanciado via **new Worker('module-training.js')**. O arquivo **controller** do worker intercepta mensagens disparadas via **postMessage** e gerencia eventos de progresso de treinamento, emissão de logs por época e sinalização de conclusão da etapa de treino.

> **📁 No código.** O worker é criado em [src/index.js:75-77](../src/index.js#L75-L77):
>
> ```js
> const mlWorker = new Worker("/src/workers/modelTrainingWorker.js", { type: "module" });
> ```
>
> O `type: "module"` é o que permite usar `import` dentro do worker. Logo depois, o `index.js` liga o worker ao [WorkerController](../src/controller/WorkerController.js) e **dispara o primeiro treino** com os usuários padrão (`w.triggerTrain(users)`, [linhas 80-86](../src/index.js#L80-L86)). O `await userService.getDefaultUsers()` no nível superior (*top-level await*) só é permitido porque o script é um módulo. O `index.js` não declara funções: é o *composition root*, o ponto em que services, views, worker e controllers são montados ([linhas 66-118](../src/index.js#L66-L118)).
>
> **As mensagens** (nomes em [src/events/constants.js:14-22](../src/events/constants.js#L14-L22)):
>
> - **UI → worker:** `{ action: 'train:model' | 'recommend', ... }`, enviadas por `triggerTrain` e `triggerRecommend` ([WorkerController.js:72-78](../src/controller/WorkerController.js#L72-L78)).
> - **worker → UI:** `{ type: 'progress:update' | 'training:log' | 'training:complete' | 'recommend', ... }`, recebidas em `worker.onmessage` ([WorkerController.js:45-69](../src/controller/WorkerController.js#L45-L69)), que converte cada uma no evento da aplicação correspondente (`dispatch*`).
>
> No worker, a recepção é uma tabela de despacho ([modelTrainingWorker.js:441-449](../src/workers/modelTrainingWorker.js#L441-L449)): o `onmessage` separa `action` do resto dos dados e chama `trainModel` ou `recommend`. Ações desconhecidas são ignoradas.
>
> Os quatro papéis do controller estão resumidos no comentário do worker ([linhas 15-19](../src/workers/modelTrainingWorker.js#L15-L19)):
> - `onTrainModel` zera `#alreadyTrained` e chama `triggerTrain` ([WorkerController.js:23-26](../src/controller/WorkerController.js#L23-L26));
> - `onTrainingComplete` marca `#alreadyTrained = true` ([linhas 27-29](../src/controller/WorkerController.js#L27-L29));
> - `onRecommend` só repassa o pedido se o treino já terminou, o que evita chamar `predict` sem modelo ([linhas 31-36](../src/controller/WorkerController.js#L31-L36));
> - `onmessage` é "o mais utilizado". A lista `eventsToIgnoreLogs` ([linhas 38-44](../src/controller/WorkerController.js#L38-L44)) evita imprimir no console as mensagens de progresso e de log, que seriam 100 por treino.
>
> Os controllers não se chamam diretamente: publicam e assinam eventos pela classe estática [src/events/events.js](../src/events/events.js), com pares `onX(callback)` / `dispatchX(data)` sobre `document.addEventListener` e `document.dispatchEvent(new CustomEvent(nome, { detail }))`. O payload sempre viaja em `event.detail`. Assim, o `ProductController` não precisa conhecer o `WorkerController`, por exemplo. Os nomes da UI seguem o formato `domínio:ação` ([constants.js:1-12](../src/events/constants.js#L1-L12)).
>
> **🔄 Na versão final do código.** O resumo cita `new Worker('module-training.js')`; o arquivo final é `/src/workers/modelTrainingWorker.js`, criado como módulo.
>
> **⚠️ Bugs no barramento** ([events.js:52-75](../src/events/events.js#L52-L75)):
> - `onTFVisLogs`/`dispatchTFVisLogs` e `onTFVisorData`/`dispatchTFVisorData` usam `events.tfvisLogs` e `events.tfvisData`, chaves que **não existem** em `events`. O nome do evento vira a string `"undefined"`. Os logs de treino funcionam por coincidência, porque quem dispara e quem escuta usam o mesmo nome errado, e os dois eventos acabam compartilhando esse nome.
> - `onProgressUpdate` está declarado duas vezes ([linhas 77-81](../src/events/events.js#L77-L81) e [139-143](../src/events/events.js#L139-L143)); a segunda definição, idêntica, sobrescreve a primeira.
> - O worker nunca envia `tfvis:data`, e ninguém escuta `onTFVisorData`.

### Seção 3: Carregamento do Catálogo em Memória (data/products.json)

A primeira etapa de execução no worker consiste no carregamento assíncrono da base de produtos via **fetch('data/products.json')**. O catálogo contendo os identificadores, nomes e categorias dos produtos é armazenado em memória na thread secundária, preparando os dados para a etapa de vetorização e criação dos tensores.

> **📁 No código.** O carregamento fica em `trainModel({ users })` ([modelTrainingWorker.js:351-386](../src/workers/modelTrainingWorker.js#L351-L386)), que orquestra o treino quando chega a mensagem `train:model`:
>
> 1. envia `progress: 1` para a UI (o botão vira "Training...") ([linhas 354-357](../src/workers/modelTrainingWorker.js#L354-L357));
> 2. `fetch("/data/products.json")` ([linha 360](../src/workers/modelTrainingWorker.js#L360));
> 3. `makeContext(products, users)` calcula mínimos, máximos e índices (Aula 010303);
> 4. pré-calcula o vetor de cada produto em `context.productVectors`, com nome, metadados e vetor ([linhas 364-370](../src/workers/modelTrainingWorker.js#L364-L370));
> 5. guarda o contexto em `_globalCtx` ([linha 373](../src/workers/modelTrainingWorker.js#L373)), que será reutilizado em `recommend`. O comentário admite: "O ideal é que esteja em um BD de Vetores" (Aula 010307);
> 6. `createTrainingData` → `configureNeuralNetAndTrain` → guarda o modelo em `_model` ([linhas 375-377](../src/workers/modelTrainingWorker.js#L375-L377));
> 7. depois de `setTimeout(..., 1000)`, envia `progress: 100` e `training:complete` ([linhas 379-385](../src/workers/modelTrainingWorker.js#L379-L385)).
>
> O atraso de 1 segundo provavelmente existe só para dar tempo de o spinner e os gráficos aparecerem (efeito visual). As duas variáveis globais do worker são `_globalCtx` e `_model` ([linhas 59-60](../src/workers/modelTrainingWorker.js#L59-L60)); `_model` fica `null` até o primeiro treino terminar.
>
> **O catálogo** ([data/products.json](../data/products.json)) tem 10 produtos com `id`, `name`, `category`, `price` e `color`, em 4 categorias (eletrônicos, vestuário, calçados, acessórios) e 8 cores. Além do `id`, do nome e da categoria citados na aula, **preço e cor** também entram na rede. Na thread principal, o mesmo arquivo é lido por `ProductService.getProducts()` ([ProductService.js:2-5](../src/service/ProductService.js#L2-L5)) para desenhar os cards; o `ProductController.init()` os desenha com os botões desabilitados, porque ainda não há usuário selecionado ([ProductController.js:21-26](../src/controller/ProductController.js#L21-L26)).
>
> **⚠️ Código morto.** `getProductById` e `getProductsByIds` ([ProductService.js:7-15](../src/service/ProductService.js#L7-L15)) não são usados em lugar nenhum.

---

## Aula 010303: Mapeamento e Vetorização de Produtos em Tensores no TensorFlow.js

### Seção 1: Vetorização e One-Hot Encoding de Categorias de Produtos

Para alimentar a rede neural no TensorFlow.js, as informações categóricas do catálogo de produtos são convertidas em estruturas matriciais por meio de **One-Hot Encoding**. Cada categoria (como Eletrônicos, Vestuário ou Calçados) é representada por um vetor binário com o valor 1 na posição correspondente e 0 nas demais posições.

> **📁 No código.** As anotações da Videoaula 03 ([src/index.js:48-52](../src/index.js#L48-L52)) situam esta etapa: "Já criamos contexto para usar no treinamento e na predição. Vamos transformar em Tensores". Primeiro, `makeContext` ([modelTrainingWorker.js:76-143](../src/workers/modelTrainingWorker.js#L76-L143)) descobre as categorias e cores distintas (`new Set` remove as repetidas, [linhas 89-90](../src/workers/modelTrainingWorker.js#L89-L90)) e cria mapas nome → posição ([linhas 93-102](../src/workers/modelTrainingWorker.js#L93-L102)). Com o catálogo atual, eles ficam:
>
> ```js
> categoriesIndex = { "eletrônicos": 0, "vestuário": 1, "calçados": 2, "acessórios": 3 }
> colorsIndex     = { preto: 0, prata: 1, azul: 2, branco: 3, vermelho: 4, bege: 5, cinza: 6, marrom: 7 }
> ```
>
> Depois, `oneHotWeighed` ([linhas 145-146](../src/workers/modelTrainingWorker.js#L145-L146)) gera o vetor:
>
> ```js
> tf.oneHot(index, length).cast("float32").mul(weight)
> ```
>
> - `tf.oneHot` cria o vetor de zeros com um único 1. Ele gera inteiros (`int32`), por isso o `cast("float32")` antes de multiplicar pelo peso.
> - O **one-hot também é aplicado à cor**, não só à categoria.
> - Diferente do `exemplo-00`, onde o one-hot foi escrito à mão, aqui ele é calculado a partir dos dados. Se o catálogo ganhar uma categoria nova, o vetor cresce sozinho.
>
> **⚠️ Comentário × código.** O comentário da [linha 88](../src/workers/modelTrainingWorker.js#L88) fala em "garantir que não venham idades repetidas", mas o `Set` logo abaixo remove **cores e categorias** repetidas, não idades.

### Seção 2: Aplicação do Vetor de Pesos por Categoria e Normalização

Os vetores categóricos resultantes do One-Hot Encoding são multiplicados por um vetor de pesos por categoria, ajustando a importância relativa de cada segmento na recomendação. Atributos numéricos contínuos dos produtos (como preços ou notas de avaliação) são submetidos ao processo de **Normalização no intervalo [0, 1]**, evitando que grandezas numéricas elevadas distorçam as operações matemáticas dos neurônios da rede.

> **📁 No código.** A multiplicação é o `.mul(weight)` do `oneHotWeighed`: o one-hot da categoria sai com 0.4 na posição ativa, e o da cor, com 0.3. A normalização é a função `normalize` ([linha 75](../src/workers/modelTrainingWorker.js#L75)), comentada nas [linhas 70-73](../src/workers/modelTrainingWorker.js#L70-L73):
>
> ```js
> const normalize = (value, min, max) => (value - min) / (max - min || 1);
> ```
>
> É a mesma **normalização min-max** do `exemplo-00`, agora calculada no código ("normalização similar a feita no exemplo 00 porém com código", [linha 77](../src/workers/modelTrainingWorker.js#L77)). O `|| 1` evita divisão por zero quando todos os valores são iguais. Exemplo do comentário: preço 129.99, com mínimo 39.99 e máximo 199.99, vira `(129.99 − 39.99) / 160 = 0.5625 ≈ 0.56`.
>
> **Vetor de um produto** (`encodeProduct`, [linhas 148-173](../src/workers/modelTrainingWorker.js#L148-L173)), com **14 posições** = 2 + 4 categorias + 8 cores (`dimensions`, [linha 141](../src/workers/modelTrainingWorker.js#L141)). Esses números vêm dos dados atuais e mudam se o catálogo mudar.
>
> | Posição | Característica | Transformação | Peso |
> |---|---|---|---|
> | 0 | preço | min-max (0 a 1) | × 0.2 |
> | 1 | idade média de quem comprou o produto | min-max (0 a 1) | × 0.1 |
> | 2–5 | categoria | one-hot | × 0.4 |
> | 6–13 | cor | one-hot | × 0.3 |
>
> O retorno é um `tf.Tensor1D`, resultado de `tf.concat1d([price, age, category, color])`.
>
> **A idade média dos compradores** (`productAvgAgeNorm`, [linhas 104-127](../src/workers/modelTrainingWorker.js#L104-L127)) é o que liga produtos a perfis de idade ("Colocando média de usuários que compraram esse mesmo produto", anotação da Videoaula 03, [linhas 32-34](../src/workers/modelTrainingWorker.js#L32-L34)). Para cada produto, calcula-se a idade média de quem o comprou, normalizada entre 22 e 30 anos. Se ninguém comprou, usa-se `midAge = (minAge + maxAge) / 2`, um valor neutro (o meio da faixa) para não puxar o produto para "jovem" nem para "velho". Com os dados atuais:
>
> | Produto | Compradores (idades) | Média | Normalizado |
> |---|---|---|---|
> | Fones de Ouvido Sem Fio | 25, 27, 28 | 26,67 | 0,58 |
> | Relógio Inteligente | 25, 22 | 23,5 | 0,19 |
> | Caixa de Som Bluetooth | 27, 22 | 24,5 | 0,31 |
> | Camiseta Estampada | 30 | 30 | 1,00 |
> | Calça Jeans Slim | 30, 28 | 29 | 0,88 |
> | Tênis Esportivo | 22, 28 | 25 | 0,38 |
> | Sandália, Boné, Mochila, Óculos | ninguém | 26 (`midAge`) | 0,50 |
>
> Pelo mesmo raciocínio neutro, `encodeProduct` usa `?? 0.5` se o produto não estiver no mapa ([linha 158](../src/workers/modelTrainingWorker.js#L158)).
>
> **🔄 Na versão final do código.** "Notas de avaliação" foi um exemplo genérico do professor: o catálogo não tem esse campo. Os atributos contínuos normalizados são o **preço** e a **idade média dos compradores**.

### Seção 3: Construção da Matriz de Tensores (tf.tensor2d)

Os dados processados dos produtos são convertidos em um tensor bidimensional de alta performance usando o método **tf.tensor2d()** do TensorFlow.js. A matriz resultante permanece retida na memória da background thread, pronta para se conectar às entradas e saídas do modelo supervisionado.

> **📁 No código.** Cada produto vira um **tensor 1D**, que é convertido em array comum com `.dataSync()` e guardado em `context.productVectors`, dentro de `_globalCtx` ([linhas 364-373](../src/workers/modelTrainingWorker.js#L364-L373)). O `tf.tensor2d` aparece em dois momentos:
>
> - em `createTrainingData`, para montar os dados de treino `xs` (`[50, 28]`) e `ys` (`[50, 1]`) (Aula 010304);
> - em `recommend`, para montar todos os pares (usuário, produto) de uma vez, com formato `[10, 28]` (Aula 010306).
>
> O worker tem um exemplo comentado ([linhas 231-265](../src/workers/modelTrainingWorker.js#L231-L265)) que mostra um usuário antes e depois da codificação: "o modelo NÃO vê nomes ou palavras. Ele vê um VETOR NUMÉRICO".
>
> **⚠️ Exemplo comentado incoerente.** No vetor ilustrativo das [linhas 257-262](../src/workers/modelTrainingWorker.js#L257-L262), o one-hot de cores `1, 0, 0` é descrito como "preto e cinza ativos", mas só a primeira posição (preto) está ativa. Além disso, o exemplo usa 3 categorias e 3 cores e não aplica os `WEIGHTS`; os vetores reais têm 14 posições e valores ponderados (0.4 na categoria, 0.3 na cor).
>
> **⚠️ Vazamento de memória.** Nenhum tensor é liberado com `dispose()` ou `tf.tidy()`. Cada treino e cada recomendação deixam tensores na memória do worker. Num exemplo de aula isso não pesa, mas numa aplicação real a memória cresceria a cada uso.

---

## Aula 010304: Mapeamento de Usuários, Histórico de Compras e Estrutura dos Tensores de Treino

### Seção 1: Estruturação dos Dados de Usuários (data/users.json)

A base de usuários (armazenada em **data/users.json**) é carregada no worker e estruturada para compor o conjunto de treinamento. Atributos demográficos dos clientes, como a idade, são extraídos e submetidos à escala de normalização matemática:

***Idade_Normalizada = (Idade_Atual - Idade_Mínima) / (Idade_Máxima - Idade_Mínima)***

> **📁 No código.** As anotações da Videoaula 04 ([src/index.js:54-56](../src/index.js#L54-L56)) abrem esta parte: "Na aula anterior transformamos os dados de produtos em tensores, normalizando valores; agora vamos normalizar usuários e produtos".
>
> Em `makeContext` ([linhas 78-82](../src/workers/modelTrainingWorker.js#L78-L82)), a faixa de idade é calculada a partir dos usuários: `minAge = 22` (Diego) e `maxAge = 30` (Camila). A fórmula da aula é exatamente a função `normalize`. Por exemplo, Bruno (27): `(27 − 22) / (30 − 22) = 0.625`.
>
> **🔄 Na versão final do código.** O worker **não** lê `data/users.json`: a thread principal carrega os usuários (`UserService.getDefaultUsers()`, que também grava no `sessionStorage`) e os **envia** na mensagem `train:model` ([src/index.js:85-86](../src/index.js#L85-L86)). Quando se clica em **Train Model**, os usuários vêm do `sessionStorage` ([ModelTrainingController.js:57-61](../src/controller/ModelTrainingController.js#L57-L61)). Assim, o treino usa as compras atuais da tela, inclusive as adicionadas ou removidas.

### Seção 2: Agregação do Histórico de Compras por Cliente

Para cada cliente da base, o sistema agrega o histórico de compras ativas, gerando um vetor de preferências que registra o volume e os tipos de produtos já adquiridos. Esse histórico atua como o rótulo de destino (target/label) para o aprendizado supervisionado da rede neural.

> **📁 No código.** O vetor de preferências é calculado por `encodeUser` ([modelTrainingWorker.js:175-196](../src/workers/modelTrainingWorker.js#L175-L196)), que gera um tensor `[1, 14]` no mesmo formato de um produto:
>
> - **Com compras** ([linhas 176-184](../src/workers/modelTrainingWorker.js#L176-L184)): `tf.stack(compras codificadas).mean(0)`. O `stack` empilha os vetores das compras numa matriz (uma linha por compra), e o `mean(0)` tira a média de cada coluna. O cliente vira **"o produto médio que ele compra"**. Na posição "idade" entra a média das idades médias dos produtos comprados, e não a idade do próprio cliente.
> - **Sem compras** ([linhas 186-195](../src/workers/modelTrainingWorker.js#L186-L195)): zeros em tudo, exceto a idade normalizada × 0.1, porque é a única informação disponível (Aula 010306).
> - `reshape([1, dimensions])` dá o formato de "1 linha" esperado pelas operações seguintes.
>
> **🔄 Na versão final do código.** O histórico tem **dois** papéis diferentes, e só um deles é rótulo:
> 1. a **média** das compras vira o vetor do usuário, que faz parte da **entrada** da rede;
> 2. o **rótulo** é, para cada par (usuário, produto), um simples "comprou (1) ou não (0)" (Seção 3).
>
> O vetor também não registra o volume: comprar duas vezes o mesmo produto só muda a média.
>
> **⚠️ Dados incoerentes entre si.** Em [data/users.json](../data/users.json), algumas compras têm cor diferente da do catálogo:
> - a "Camiseta Estampada" da Camila é `vermelho` ([users.json:54](../data/users.json#L54)), mas no catálogo é `branco` ([products.json:28](../data/products.json#L28));
> - o "Tênis Esportivo" de Diego e de Eduarda é `branco` ([users.json:89](../data/users.json#L89) e [110](../data/users.json#L110)), mas no catálogo é `vermelho` ([products.json:42](../data/products.json#L42)).
>
> Como `encodeUser` codifica os dados **da compra**, e não os do catálogo, os vetores desses clientes usam as cores trocadas. Isso não quebra o código (as duas cores existem no `colorsIndex`), mas enfraquece a ligação entre o cliente e o produto que ele realmente comprou.

### Seção 3: Formatação dos Pares de Entrada (Inputs) e Saída (Targets)

O worker constrói dois tensores bidimensionais correlacionados: o tensor de entradas (contendo o perfil normalizado dos clientes) e o tensor de saídas esperadas (contendo a distribuição de consumo de produtos). Essa formatação em tensores alinhados permite que o TensorFlow.js aprenda as relações não-lineares entre perfis de compradores e itens do catálogo.

> **📁 No código** — `createTrainingData` ([modelTrainingWorker.js:198-229](../src/workers/modelTrainingWorker.js#L198-L229)):
>
> ```js
> context.users.filter((u) => u.purchases.length).forEach((user) => {
>   const userVector = encodeUser(user, context).dataSync();
>   context.products.forEach((product) => {
>     const productVector = encodeProduct(product, context).dataSync();
>     const label = user.purchases.some((purchase) => purchase.name === product.name ? 1 : 0);
>     inputs.push([...userVector, ...productVector]);   // 14 + 14 = 28 números
>     labels.push(label);
>   });
> });
> // xs: tensor2d [50, 28]   ys: tensor2d [50, 1]
> ```
>
> - O **filtro** ([linhas 202-205](../src/workers/modelTrainingWorker.js#L202-L205)) tira do treino quem não tem compras (o Josézin). O comentário explica: "necessário para o botão train model funcionar", porque o **Train Model** envia os usuários do `sessionStorage`, onde o Josézin está.
> - Cada exemplo de treino é um **par (usuário, produto)**: 5 usuários × 10 produtos = **50 exemplos**, dos quais **12** são positivos (as 12 compras).
> - `inputDimension: context.dimensions * 2` = 28, o vetor do usuário mais o do produto ([linha 227](../src/workers/modelTrainingWorker.js#L227)).
> - Os comentários da Videoaula 04 resumem o trabalho: "dizendo pra rede neural quem comprou o quê... O pré-processamento é o que dá mais trabalho" ([linhas 36-41](../src/workers/modelTrainingWorker.js#L36-L41)).
>
> **🔄 Na versão final do código.** O resumo descreve uma entrada só com o perfil do cliente e uma saída com a distribuição de consumo por produto (uma saída por item do catálogo). O código final formula o problema como **classificação binária sobre o par (usuário, produto)**: a entrada junta cliente **e** produto (28 números), e a saída é **um único número**, "comprou ou não". Para recomendar, a rede é consultada uma vez para cada produto (Aula 010306). Uma vantagem provável dessa escolha: o tamanho da rede não depende do número de produtos do catálogo.
>
> **⚠️ Rótulo booleano.** `some(p => p.name === product.name ? 1 : 0)` ([linhas 212-214](../src/workers/modelTrainingWorker.js#L212-L214)) devolve `true`/`false`, e não `1`/`0`: o ternário está dentro do callback, e o `some` converte o resultado em booleano. O TF.js converte booleanos em números, então o treino funciona, mas o mais claro seria `user.purchases.some(p => p.name === product.name) ? 1 : 0`.

---

## Aula 010305: Construção, Configuração e Treinamento da Rede Neural (Configure, Neural Match & Train)

### Seção 1: Arquitetura da Rede Neural Sequencial (tf.sequential)

O treinamento do modelo é orquestrado pela função **configureNeuralNetworkAndTrain(context)**. A rede neural é instanciada utilizando a API sequencial do TensorFlow.js (**tf.sequential()**) com a seguinte estrutura de camadas:

- **Camada de Entrada e Oculta Densa:** Adicionada via **tf.layers.dense()** com neurônios configurados e função de ativação **ReLU** para capturar interações não-lineares entre idade, preferências e categorias.
- **Camada de Saída Densa:** Possui dimensionalidade equivalente ao total de produtos do catálogo, utilizando a função de ativação **Sigmoid** (ou Softmax) para gerar scores individuais de probabilidade de compra entre 0 e 1 para cada item.

> **📁 No código.** As anotações da Videoaula 05 ([src/index.js:58-59](../src/index.js#L58-L59)): "Agora vamos treinar nosso modelo usando todos os dados". A função é `configureNeuralNetAndTrain(trainData)` ([modelTrainingWorker.js:270-349](../src/workers/modelTrainingWorker.js#L270-L349)): recebe `{ xs, ys, inputDimension }` e devolve `Promise<tf.Sequential>`, o modelo treinado. As camadas ([linhas 277-322](../src/workers/modelTrainingWorker.js#L277-L322)):
>
> | Camada | Unidades | Ativação | Por quê (segundo os comentários do código) |
> |---|---|---|---|
> | Dense (entrada) | 128 | ReLU | "muitos 'olhos' para detectar padrões"; recebe `inputShape: [28]` |
> | Dense (oculta 1) | 64 | ReLU | "começa a comprimir informação" |
> | Dense (oculta 2) | 32 | ReLU | "destilando as informações mais importantes" |
> | Dense (saída) | **1** | Sigmoid | "retornar apenas uma pontuação de recomendação" entre 0 e 1 |
>
> - **Dense** (camada densa ou totalmente conectada): cada neurônio recebe todas as saídas da camada anterior. Só a primeira precisa de `inputShape` ("não é necessário o INPUTSHAPE novamente").
> - **ReLU** (*Rectified Linear Unit*, unidade linear retificada): `max(0, x)`. Mantém só os sinais positivos e introduz a não-linearidade necessária para aprender padrões que não são retas.
> - **Sigmoid** (sigmoide): `1 / (1 + e^-x)`. Comprime qualquer número para o intervalo (0, 1), por isso a saída pode ser lida como probabilidade: "0.9 = recomendação forte, 0.1 = recomendação fraca".
> - **Formato de funil** (128 → 64 → 32 → 1): o próprio código admite que "Especialistas em ML podem não aprovar. Foram adicionadas camadas para o modelo se adaptar mais" ([linhas 285-290](../src/workers/modelTrainingWorker.js#L285-L290)). Para apenas 50 exemplos, essa rede é grande e tende a **decorar** os dados (*overfitting*, sobreajuste).
>
> **🔄 Na versão final do código.**
> - O nome ficou `configureNeuralNetAndTrain(trainData)`, e não `configureNeuralNetworkAndTrain(context)`; ela recebe os dados de treino já prontos, não o contexto.
> - A saída tem **1 neurônio**, não um por produto, por causa da formulação em pares (usuário, produto) vista na Aula 010304.
> - Das duas ativações citadas, ficou a **Sigmoid**. Como cada par é uma pergunta "sim ou não" independente, ela é a escolha natural. O Softmax (usado no `exemplo-00`) serve quando as probabilidades de várias classes precisam somar 100%, o que só faria sentido na versão "uma saída por produto".
>
> **⚠️ Comentário desatualizado.** O comentário da [linha 273](../src/workers/modelTrainingWorker.js#L273) fala em `trainData.inputDim` (e num exemplo de 20 números), mas a propriedade usada é `trainData.inputDimension`, que vale 28.

### Seção 2: Compilação com Otimizador Adam e Loss Function

A compilação da rede (**model.compile()**) utiliza o otimizador **Adam** para convergência rápida e estável dos pesos, combinada com a função de perda **MSE (Mean Squared Error)** ou **Binary Crossentropy** para medir a divergência entre as recomendações previstas e as compras reais.

> **📁 No código** ([modelTrainingWorker.js:324-328](../src/workers/modelTrainingWorker.js#L324-L328)):
>
> ```js
> model.compile({
>   optimizer: tf.train.adam(0.01),
>   loss: "binaryCrossentropy",
>   metrics: ["accuracy"],
> });
> ```
>
> - **Adam** (*Adaptive Moment Estimation*, estimativa adaptativa de momentos) ajusta a taxa de aprendizado de cada peso automaticamente, o que o torna uma escolha padrão e robusta. A taxa de **0.01** é dez vezes maior que o padrão (0.001). Provavelmente foi escolhida para convergir rápido num conjunto pequeno.
> - **`binaryCrossentropy`** (entropia cruzada binária): é a perda adequada quando a saída é sigmoide e o rótulo é 0 ou 1. Penaliza fortemente previsões confiantes e erradas.
> - **`accuracy`** (acurácia): fração de acertos, considerando o limiar de 0.5. No TF.js ela aparece nos logs como `logs.acc`.
>
> **🔄 Na versão final do código.** Das duas perdas citadas, ficou a **`binaryCrossentropy`**. O MSE (*Mean Squared Error*, erro quadrático médio) também funciona, mas costuma aprender mais devagar em classificação. **Para comparar:** troque `loss: "binaryCrossentropy"` por `loss: "meanSquaredError"`, recarregue a página e observe a curva de erro no painel do tfjs-vis.

### Seção 3: Treinamento Iterativo (model.fit) e Emissão de Métricas em Tempo Real

O treinamento é executado por um número definido de épocas via **model.fit()**. Durante cada época, o callback interno envia dados de acurácia e perda (loss) para a thread principal via **postMessage**, atualizando a barra de progresso e o painel de logs na interface sem comprometer o desempenho da UI.

> **📁 No código** ([modelTrainingWorker.js:331-346](../src/workers/modelTrainingWorker.js#L331-L346)):
>
> - **`epochs: 100`:** passagens completas pelo conjunto de treino. Com 50 exemplos, é rápido; provavelmente o valor foi escolhido para que as curvas fiquem bem visíveis nos gráficos.
> - **`batchSize: 32`:** quantos exemplos são processados antes de cada atualização dos pesos. Com 50 exemplos, são 2 lotes por época (32 + 18). O 32 é o padrão mais comum do TF.js e do Keras.
> - **`shuffle: true`:** embaralha os exemplos a cada época, para a rede não aprender a ordem dos dados.
> - **`callbacks.onEpochEnd`:** a cada época, envia `{ type: 'training:log', epoch, loss, accuracy: logs.acc }` ([linhas 336-344](../src/workers/modelTrainingWorker.js#L336-L344)). O comentário resume: "Precisão aumenta cada ciclo e erro diminui".
>
> **O painel de logs** é o visor do **tfjs-vis** ("usa biblioteca do tensorflow tfvis que exibe gráficos conforme formos treinando o modelo", [src/index.js:32](../src/index.js#L32)). O caminho da mensagem é: worker → `WorkerController` → evento → `TFVisorController` ([linhas 24-32](../src/controller/TFVisorController.js#L24-L32)) → [TFVisorView](../src/view/TFVisorView.js). Em detalhe:
> - `tfvis.visor().open()` abre o painel lateral assim que a página carrega ([TFVisorView.js:13](../src/view/TFVisorView.js#L13));
> - `handleTrainingLog` acumula os pontos e redesenha dois gráficos de linha ("Precisão do Modelo" e "Erro de Treinamento") na aba "Treinamento", lado a lado (`width: '49%'`, para caberem com folga) e com 300 px de altura ([linhas 31-65](../src/view/TFVisorView.js#L31-L65));
> - a cada novo treino, `resetDashboard()` limpa os dados ([linhas 22-29](../src/view/TFVisorView.js#L22-L29)).
>
> As anotações da Videoaula 05 no worker registram o resultado: "Agora o treinamento já é realizado, já conseguimos ver o modelo executado" ([linhas 43-45](../src/workers/modelTrainingWorker.js#L43-L45)).
>
> **🔄 Na versão final do código.** Não existe barra de progresso por época: o worker só envia `progress: 1` no início e `progress: 100` no fim. O "progresso" na tela é o botão com spinner "Training...", que volta a "Train Recommendation Model" quando chega o 100 ([ModelTrainingView.js:52-60](../src/view/ModelTrainingView.js#L52-L60)). Quem evolui época a época são os gráficos do tfjs-vis.
>
> **⚠️ Código morto.** `TFVisorView.renderData` ([linhas 16-21](../src/view/TFVisorView.js#L16-L21)) guarda pesos, catálogo e usuários, mas não é chamada por ninguém (resquício, ligado ao `tfvis:data` que o worker nunca envia).

---

## Aula 010306: Inferência de Recomendações, Resolução de Cold Start e Reordenação Dinâmica

### Seção 1: Predição com model.predict() e Resolução de Cold Start

Com a rede neural treinada, a inferência é acionada pelo método **model.predict()**. Para clientes novos sem compras prévias (problema de **Cold Start**, como o usuário Zezinho), o modelo analisa seus atributos demográficos (idade) e os aproxima dos perfis de compradores com características semelhantes, gerando uma lista de recomendação coerente baseada no comportamento do grupo analógico.

> **📁 No código.** As anotações da Videoaula 06 ([src/index.js:61-63](../src/index.js#L61-L63)): "Vamos treinar usuário ou reconhecer usuários que não tem compra. Por fim, fazer recomendações". A função é `recommend(user, ctx)` ([modelTrainingWorker.js:387-439](../src/workers/modelTrainingWorker.js#L387-L439)), seguindo os passos numerados nos comentários:
>
> 1. se ainda não há modelo, sai sem fazer nada ([linha 388](../src/workers/modelTrainingWorker.js#L388));
> 2. `encodeUser` gera o vetor do usuário ([linha 395](../src/workers/modelTrainingWorker.js#L395));
> 3. para cada produto, monta o par `[...userVector, ...productVector]` (28 números) ([linhas 406-408](../src/workers/modelTrainingWorker.js#L406-L408));
> 4. `tf.tensor2d(inputs)` cria um tensor `[10, 28]` com todos os pares ([linha 412](../src/workers/modelTrainingWorker.js#L412));
> 5. `_model.predict(inputTensor)` roda a rede em **todos os pares de uma vez** ([linha 417](../src/workers/modelTrainingWorker.js#L417));
> 6. `dataSync()` traz as 10 pontuações para um array JS ([linha 420](../src/workers/modelTrainingWorker.js#L420));
> 7. junta cada pontuação ao seu produto e ordena do maior `score` para o menor ([linhas 422-430](../src/workers/modelTrainingWorker.js#L422-L430));
> 8. envia `{ type: 'recommend', user, recommendations }` para a UI ([linhas 434-438](../src/workers/modelTrainingWorker.js#L434-L438)).
>
> **Como o cold start funciona de fato.** O vetor do Josézin é `[0, idadeNorm × 0.1, 0, 0, 0, 0, 0, …]`: só a posição da idade tem valor. Com 30 anos (a idade máxima da base), fica `1 × 0.1 = 0.1`. A única coisa que a rede consegue comparar é essa idade com a "idade média de quem compra cada produto" (posição 1 do vetor do produto, tabela da Aula 010303). Ou seja, ele é aproximado dos compradores **de idade parecida** por meio dos produtos que eles compram, e não por uma busca direta de clientes vizinhos.
>
> **Para experimentar:** mude `age: 30` do Josézin em [src/index.js:116](../src/index.js#L116) para outra idade **dentro da faixa 22–30** (por exemplo, 22, a idade do Diego). O `browser-sync` recarrega a página; aguarde o fim do treino, selecione o Josézin e compare a ordem dos produtos. Idades fora da faixa saem do intervalo [0, 1] no primeiro treino, porque ele usa só os usuários do JSON para calcular `minAge`/`maxAge`.
>
> **⚠️ Parâmetro não usado.** `recommend` recebe `ctx`, mas lê `_globalCtx` diretamente ([linha 389](../src/workers/modelTrainingWorker.js#L389)); o handler já passa `_globalCtx` ([linha 443](../src/workers/modelTrainingWorker.js#L443)), então o parâmetro é redundante.

### Seção 2: Testes Práticos e Reordenação Dinâmica do Catálogo

A experiência prática valida a dinâmica de recomendações em tempo real para múltiplos perfis:

- **Perfil Eletrônicos (Bruno / Diego):** A compra de fones de ouvido eleva a probabilidade de recomendar caixas de som Bluetooth, relógios inteligentes e tênis esportivos.
- **Reordenação Dinâmica:** Ao adicionar ou remover itens do carrinho de um usuário na interface, a predição é recalculada e a lista de produtos é reordenada instantaneamente na tela.

> **📁 No código.** O perfil de eletrônicos já está nos dados: Bruno comprou fones e caixa de som; Diego, relógio, caixa de som e tênis; e os fones aparecem junto com o tênis nas compras da Eduarda. É por isso que os eletrônicos e o tênis tendem a subir juntos para esses perfis. As pontuações exatas mudam a cada treino, porque os pesos iniciais da rede são aleatórios e os exemplos são embaralhados.
>
> **Como a reordenação acontece:**
> - **Ao selecionar um usuário**, o `ProductController` dispara `recommend` automaticamente ([ProductController.js:30-34](../src/controller/ProductController.js#L30-L34)), e a lista é redesenhada na ordem recebida quando chega `recommendations:ready` ([linhas 36-38](../src/controller/ProductController.js#L36-L38)). Se o treino ainda não terminou, o `WorkerController` ignora o pedido.
> - O botão **Run Recommendation** só é habilitado quando há um usuário selecionado **e** o modelo já foi treinado ([ModelTrainingController.js:31-41](../src/controller/ModelTrainingController.js#L31-L41)); ele busca a versão atualizada do usuário no storage antes de pedir a recomendação.
>
> **🔄 Na versão final do código.** Ao comprar ou remover um item, os dados mudam no `sessionStorage`, mas a lista **não** se reordena sozinha: é preciso clicar nos botões. Também não há "carrinho": o **Buy Now** grava direto no histórico de compras do usuário. **Para repetir o teste da aula:**
> 1. selecione o Diego (que ainda não tem fones) e compre (**Buy Now**) os "Fones de Ouvido Sem Fio";
> 2. clique em **Run Recommendation**: o vetor do Diego é recalculado com a compra nova, usando o modelo atual;
> 3. para que o modelo também aprenda com a compra nova, clique em **Train Model**, espere o botão voltar ao normal e clique de novo em **Run Recommendation**;
> 4. para ver o efeito da remoção, clique numa compra em "Past Purchases" e repita os passos 2 e 3.

---

## Aula 010307: Extensão para Produção: Bancos de Dados Vetoriais (ChromaDB / PostGIS) e Datasets do Kaggle

### Seção 1: Escalonamento para Produção com Bancos de Dados Vetoriais

Em ambientes de produção corporativa com milhões de produtos e clientes, o processamento de tensores em memória no navegador deve ser estendido para infraestruturas corporativas. Recomenda-se a utilização de **Bancos de Dados Vetoriais (Vector Databases)** como **ChromaDB** ou a extensão vetorial do **PostgreSQL (PostGIS / pgvector)** para armazenar os embeddings de clientes e produtos diretamente na base de dados.

> **📁 No código.** Hoje os vetores ficam todos em memória, em `_globalCtx` ([modelTrainingWorker.js:372-373](../src/workers/modelTrainingWorker.js#L372-L373)), com o comentário "O ideal é que esteja em um BD de Vetores" (BD = Banco de Dados). As anotações da Videoaula 03 no topo do worker ([linhas 26-31](../src/workers/modelTrainingWorker.js#L26-L31)) descrevem o mesmo plano: "Imaginando um ecommerce que tem milhões de produtos. Não deixar vetores em memória… Havendo um cliente novo, perguntar para o banco pela quantidade X de usuários com perfil mais parecido".
>
> Os vetores de 14 posições de `encodeProduct` e `encodeUser` são exatamente o que iria para o banco como **embeddings**: representações numéricas de produtos e clientes. O comentário de `recommend` ([linha 398](../src/workers/modelTrainingWorker.js#L398)) cita como opções Postgres, Neo4j, Pinecone e ChromaDB. O [refs.txt](../refs.txt) traz um link sobre um banco vetorial leve para o navegador (*vector storage*), além de referências sobre TF.js, aprendizado por reforço no navegador e visualizações de redes neurais.
>
> **⚠️ PostGIS × pgvector.** A extensão vetorial do PostgreSQL é o **pgvector**. O **PostGIS** é a extensão de dados **geoespaciais** (mapas, coordenadas) e não armazena embeddings. O código fala apenas em "Extensão do Postgres" ([linha 52](../src/workers/modelTrainingWorker.js#L52)).

### Seção 2: Pipeline de Inferência em Escala e Datasets do Kaggle

No pipeline em escala, o sistema executa uma busca vetorial por similaridade de cosseno (Nearest Neighbors) no banco de dados para selecionar os 100 clientes mais próximos do perfil em contexto, submetendo esses candidatos ao método **model.predict()** do TensorFlow.js para obter o ranking final. Para treinar modelos robustos, recomenda-se obter datasets com milhares de histórico de compras na plataforma **Kaggle**, permitindo construir projetos de portfólio de nível profissional em sistemas de recomendação de produtos, filmes e livros.

> **📁 No código.** O mesmo roteiro aparece em dois comentários do worker:
> - nas anotações de estudo ([linhas 47-56](../src/workers/modelTrainingWorker.js#L47-L56)): "trazer do banco os 100 clientes mais próximos do vetor do cliente no contexto e rodar o metodo predict do TFJS. Buscar bases de dados no kaggle", junto com as sugestões "Revisar o código", "E se houvesse uma categoria de estado?" e "Se fosse de filmes? O que mudaria?";
> - em `recommend` ([linhas 397-400](../src/workers/modelTrainingWorker.js#L397-L400)), numa variação que busca os **200 produtos** mais próximos do vetor do usuário e roda `predict` só neles.
>
> Os números 100 e 200 são ilustrativos. A ideia é a mesma: o banco faz uma pré-seleção barata por similaridade, e a rede neural, mais cara, ordena só os candidatos. No código atual, como o catálogo tem 10 produtos, `recommend` simplesmente avalia todos.
>
> **Similaridade de cosseno:** mede o ângulo entre dois vetores. Quanto mais parecida a "direção" deles, mais semelhantes são os perfis, independentemente do tamanho de cada vetor. **Nearest Neighbors** (vizinhos mais próximos) é a busca pelos N vetores mais semelhantes a um vetor de referência.

> **📁 Resumo do projeto `exemplo-01-ecommerce-recomendations`:**
>
> | Etapa | Onde no código | Conceito da aula |
> |---|---|---|
> | Separar UI e ML | `new Worker(...)` em [index.js:75-77](../src/index.js#L75-L77), [WorkerController.js](../src/controller/WorkerController.js) | Web Workers e mensagens (010301, 010302) |
> | Disparar o primeiro treino | `w.triggerTrain(users)` em [index.js:85-86](../src/index.js#L85-L86) | Template e fluxo da aplicação (010301) |
> | Pesos por grupo de características | `WEIGHTS` ([worker:62-67](../src/workers/modelTrainingWorker.js#L62-L67)) | Ponderação de categorias (010302) |
> | Carregar o catálogo | `fetch` em `trainModel` ([worker:360](../src/workers/modelTrainingWorker.js#L360)) | Catálogo em memória (010302) |
> | Contexto e normalização | `makeContext`, `normalize` ([worker:75-143](../src/workers/modelTrainingWorker.js#L75-L143)) | Min-max, idade média por produto (010303, 010304) |
> | Vetorizar produtos | `encodeProduct`, `oneHotWeighed` ([worker:145-173](../src/workers/modelTrainingWorker.js#L145-L173)) | One-hot com pesos, `tf.tensor2d` (010303) |
> | Vetorizar usuários | `encodeUser` ([worker:175-196](../src/workers/modelTrainingWorker.js#L175-L196)) | Histórico agregado, cold start (010304, 010306) |
> | Montar o treino | `createTrainingData` ([worker:198-229](../src/workers/modelTrainingWorker.js#L198-L229)) | Pares (usuário, produto) → 0/1 (010304) |
> | Montar, compilar e treinar | `configureNeuralNetAndTrain` ([worker:270-349](../src/workers/modelTrainingWorker.js#L270-L349)) | Dense + ReLU + Sigmoid, Adam, binaryCrossentropy, `fit` (010305) |
> | Acompanhar o treino | `onEpochEnd` ([worker:336-344](../src/workers/modelTrainingWorker.js#L336-L344)) → [TFVisorView](../src/view/TFVisorView.js#L31-L65) | Métricas em tempo real (010305) |
> | Recomendar | `recommend` ([worker:387-439](../src/workers/modelTrainingWorker.js#L387-L439)) | `predict`, cold start (010306) |
> | Reordenar a lista | [ProductController.js:30-38](../src/controller/ProductController.js#L30-L38), [ModelTrainingController.js:57-70](../src/controller/ModelTrainingController.js#L57-L70) | Reordenação dinâmica (010306) |
> | Escalar | comentários do worker ([26-31](../src/workers/modelTrainingWorker.js#L26-L31), [47-56](../src/workers/modelTrainingWorker.js#L47-L56), [397-400](../src/workers/modelTrainingWorker.js#L397-L400)) | Bancos vetoriais, Kaggle (010307) |
