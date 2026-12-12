# Módulo 1 — Aula 2: Fundamentos Práticos de Machine Learning, TensorFlow.js e Redes Neurais do Zero

*Compilação estruturada e revisada das aulas 010201, 010202, 010203, 010204 e 010205 sobre Inteligência Artificial, visão computacional no navegador e treinamento de redes neurais do zero em Node.js.*

> **Como ler este documento.**
>
> - O texto de cada aula vem do resumo [transcricao-aulas-modulo1-02.docx](transcricao-aulas-modulo1-02.docx), completo e na ordem em que o professor apresentou o conteúdo.
> - Os blocos **📁 No código** vêm da análise do projeto ([EXEMPLO.MD](../EXEMPLO.MD)) e do próprio código ([index.js](../index.js) e [package.json](../package.json)). Eles mostram onde e como cada conceito aparece no projeto `exemplo-00`, construído nas aulas 010203 a 010205.
> - O código é a **versão final**, depois de todas as videoaulas. Durante a aula ele foi sendo construído e alterado (valores trocados para demonstrar um efeito, logs ligados e desligados), então nem sempre bate com o que foi mostrado em vídeo. Por isso há dois marcadores:
>   - **🔄 Na versão final do código**: diferença natural entre o que a aula mostrou e o estado final do projeto, com dicas de como voltar ao estado da aula para estudar;
>   - **⚠️**: problema real no estado final (inconsistência dentro do próprio código) ou erro factual do resumo.

---

## Aula 010201: Machine Learning, Deep Learning e Inteligência Artificial

### Seção 1: Desmistificação do Vocabulário e Definição de Algoritmos que Aprendem com Dados

A área de inteligência artificial é frequentemente cercada por ruídos de mercado e termos de difícil compreensão. Em termos de engenharia, o conceito de Inteligência Artificial refere-se a algoritmos projetados para executar tarefas analíticas e reconhecer padrões a partir de dados, sem qualquer equivalência direta com o funcionamento biológico do cérebro humano.

Dentro da IA, o **Machine Learning (Aprendizado de Máquina)** constitui a sub-área responsável por utilizar algoritmos matemáticos e estatísticos para identificar padrões em conjuntos de dados e realizar predições. O **Deep Learning (Aprendizado Profundo)** representa uma especialização mais profunda de Machine Learning, fundamentada no empilhamento de camadas de processamento (redes neurais) para analisar grandes volumes de dados não estruturados.

> **📁 No código.** O `exemplo-00` é um caso de **Machine Learning supervisionado**: o modelo aprende com exemplos que já trazem a resposta certa (os rótulos). O fluxo inteiro que o projeto ensina é:
>
> ```
> dados brutos → números (normalização + one-hot) → tensores → modelo → compile → fit (treino) → predict (inferência) → formatação da saída
> ```
>
> As próximas aulas percorrem cada uma dessas etapas.

### Seção 2: O Exemplo Histórico do Smartwatch e a Troca de IFs por Coleta de Dados Rotulados

Para ilustrar a mudança de paradigma do desenvolvimento condicional tradicional para o Machine Learning, apresenta-se o projeto desenvolvido entre 2015 e 2016 com o smartwatch **Samsung Moto 360**. O objetivo inicial era capturar os sensores de aceleração e giroscópio do relógio para controlar passadores de slides e apresentações através de gestos do braço.

> **⚠️** O Moto 360 é um smartwatch da **Motorola**, não da Samsung.

A abordagem convencional baseada em instruções condicionais (IFs encadeados e limiares arbitrários) mostrou-se extremamente frágil e propensa a falhas por variações de posição. A solução sustentável consistiu na <u>captura e rotulagem de amostras de dados de movimentos reais, treinando um algoritmo de classificação para generalizar padrões de movimento de forma direta e robusta</u>.

> **📁 No código.** O `exemplo-00` aplica a mesma ideia em escala mínima. Em vez de escrever IFs como "se mora em Curitiba e gosta de verde, então é basic", o código entrega à rede **dados rotulados**: cada pessoa vem com a sua categoria (`premium`, `medium` ou `basic`), em `tensorLabels` ([index.js:103-110](../index.js#L103-L110)). A partir deles, a rede aprende sozinha a regra de classificação.

### Seção 3: TensorFlow.js no Navegador, Transfer Learning e o Caso do Pac-Man com a Webcam

A biblioteca **TensorFlow.js** (disponível em *tensorflow.org/demos*) possibilita a execução, treinamento e inferência de modelos de Machine Learning e Deep Learning diretamente no navegador web do cliente em JavaScript, sem necessidade de servidores backend dedicados.

> **📁 No código.** O `exemplo-00` usa o TensorFlow.js **fora do navegador**, no Node.js, com o pacote `@tensorflow/tfjs-node` ([index.js:1](../index.js#L1)). A API é a mesma (`tf.sequential`, `tf.layers.dense`, `tf.tensor2d`...); muda só o *backend* que faz as contas (detalhes na Aula 010204, Seção 1).

A demonstração prática do Pac-Man controlado por movimentos de cabeça exemplifica a técnica de **Transferência de Aprendizado (Transfer Learning)**. O modelo base já possui o conhecimento prévio de detecção e alinhamento facial. Ao capturar poucas fotos do usuário olhando para cima, para baixo, para a esquerda e para a direita via webcam, a aplicação cria um refinamento leve na camada final de classificação, permitindo controlar o jogo em tempo real.

> **📁 No código.** Ao contrário do Pac-Man, o `exemplo-00` **não usa Transfer Learning**: a rede é criada e treinada do zero, com pesos iniciais aleatórios e nenhum conhecimento prévio.

---

## Aula 010202: Teachable Machine

### Seção 1: Apresentação da Plataforma Teachable Machine do Google

O **Teachable Machine** (teachablemachine.withgoogle.com) é uma plataforma gratuita desenvolvida pelo Google que permite criar, treinar e exportar modelos de inteligência artificial de forma totalmente visual e sem necessidade de código prévio. A ferramenta é compatível com múltiplos ecossistemas, incluindo **TensorFlow.js, Node.js, P5.js e Arduino** (para dispositivos de baixo processamento).

### Seção 2: Demonstração Visual com Webcam (Garrafa, Relógio e Controle Remoto)

Na primeira experiência prática, definem-se três classes distintas de objetos capturados pela webcam do computador:

- **Classe 1 (Garrafa):** Gravação de amostras da garrafa de água em ângulos variados.
- **Classe 2 (Relógio):** Captura do smartwatch isolado em diferentes posições.
- **Classe 3 (Controle Remoto):** Amostragem de fotos de frente e de costas do controle.

Após o treinamento executado em segundos no próprio navegador, o modelo atinge 100% de precisão na classificação em tempo real. O modelo treinado pode ser exportado como um arquivo de modelo enxuto (~500 KB a 5 MB) e integrado diretamente a aplicações web via HTML/JavaScript.

> **📁 No código.** O `exemplo-00` também classifica em **três classes** (`premium`, `medium`, `basic`, em `labelsNomes`, [index.js:105](../index.js#L105)). A diferença é que aqui escrevemos à mão o que o Teachable Machine faz visualmente: definir as classes, fornecer os exemplos rotulados e treinar. O modelo do projeto, porém, não é exportado: ele vive só na memória enquanto o script roda e é treinado de novo a cada execução.

### Seção 3: Treinamento Corporativo por Upload de Imagens (Classificação de Raças de Cães)

Para simular um cenário corporativo real de classificação de dados não estruturados, realiza-se o upload de conjuntos de dados contendo centenas de imagens rotuladas de raças de cães (Rottweiler, Shih Tzu, Pitbull e Cão Selvagem Africano).

Durante a etapa de validação, enviam-se imagens de teste que jamais foram vistas pelo modelo durante o treinamento. Ao submeter uma foto de um Shih Tzu do conjunto de teste, o modelo infere a categoria correta com elevado grau de certeza, <u>demonstrando o funcionamento essencial da rotulagem de dados e da inferência de padrões em Deep Learning</u>.

> **📁 No código.** O papel da "imagem de teste nunca vista" é feito pelo usuário **Zé** ([index.js:121-135](../index.js#L121-L135)), que não está na base de treino. Repare na diferença de escala: o Teachable Machine treinou com centenas de imagens; o `exemplo-00` treina com **3 pessoas**. Isso basta para entender o fluxo, mas não para tirar conclusões sobre a qualidade do modelo.

---

## Aula 010203: Conceito de Redes Neurais e Como Elas Aprendem

### Seção 1: Estrutura de Tensores (Tensores Multidimensionais) no TensorFlow.js

Algoritmos de Machine Learning e bibliotecas como o TensorFlow.js não processam objetos de alto nível ou strings brutas diretamente. <u>Todos os dados de entrada devem ser convertidos em uma estrutura numérica vetorial denominada **Tensor**</u>. Um tensor é uma matriz ou arranjo de números multidimensional (ex.: um array de arrays de 2 dimensões).

> **📁 No código.** Os dados "humanos" de origem aparecem comentados em [index.js:80-85](../index.js#L80-L85), só para fins didáticos (não são executados):
>
> ```js
> { nome: "Erick",  idade: 30, cor: "azul",     localizacao: "São Paulo" }
> { nome: "Ana",    idade: 25, cor: "vermelho", localizacao: "Rio" }
> { nome: "Carlos", idade: 40, cor: "verde",    localizacao: "Curitiba" }
> ```
>
> Logo abaixo, também comentado ([index.js:87-93](../index.js#L87-L93)), está o equivalente numérico. A versão que o código usa de fato é `tensorPessoasNormalizado` ([index.js:95-101](../index.js#L95-L101)), convertida em tensores 2D (matrizes) com `tf.tensor2d` ([index.js:112-114](../index.js#L112-L114)):
>
> - `inputXs`, formato `[3, 7]`: 3 pessoas (amostras) × 7 características;
> - `outputYs`, formato `[3, 3]`: 3 pessoas × 3 categorias possíveis.

### Seção 2: Categorização (One-Hot Encoding) e Normalização de Dados

A conversão de propriedades discretas de um conjunto de dados (como cor preferida ou cidade de origem) utiliza a técnica de **One-Hot Encoding (Categorização)**, ativando o valor 1 para a opção correspondente e 0 para as demais.

> **📁 No código.** Cada pessoa vira um vetor de 7 posições, nesta ordem (comentário em [index.js:88](../index.js#L88)):
>
> `[idade_normalizada, azul, vermelho, verde, São Paulo, Rio, Curitiba]`
>
> | Pessoa | Idade original | Vetor de entrada | Rótulo one-hot `[premium, medium, basic]` |
> |---|---|---|---|
> | Erick | 30 | `[0.33, 1, 0, 0, 1, 0, 0]` | premium `[1, 0, 0]` |
> | Ana | 25 | `[0, 0, 1, 0, 0, 1, 0]` | medium `[0, 1, 0]` |
> | Carlos | 40 | `[1, 0, 0, 1, 0, 0, 1]` | basic `[0, 0, 1]` |
>
> - Cor e cidade usam one-hot, e não um número sequencial (azul = 1, vermelho = 2, verde = 3), porque são categorias **sem ordem natural**: com números sequenciais a rede "acharia" que verde é maior que azul.
> - Os **rótulos** também são one-hot (`tensorLabels`, [index.js:106-110](../index.js#L106-L110)). A ordem das classes fica em `labelsNomes = ["premium", "medium", "basic"]` ([index.js:105](../index.js#L105)): o índice de cada nome corresponde à posição do `1` no rótulo e ao neurônio de saída da rede.

Atributos numéricos contínuos com escalas elevadas (como a idade das pessoas) devem passar pelo processo de **Normalização** para ajustar os valores no intervalo estrito entre 0 e 1, aplicando a fórmula:

**Idade_Normalizada = (Valor_Atual - Valor_Mínimo) / (Valor_Máximo - Valor_Mínimo)**

Em um conjunto contendo a idade mínima de Ana (18 anos = 0.0) e a idade máxima de Carlos (48 anos = 1.0), a idade intermediária de Eric (28 anos) resulta na normalização exata de **0.33**. A <u>normalização impede que variáveis de grande magnitude distorçam os cálculos matemáticos dos neurônios</u>.

> **🔄 Na versão final do código.** As idades são outras: Ana 25, Erick 30 e Carlos 40 (e o nome é grafado **Erick**). A conta continua dando **0.33** para o Erick, porque ele também fica a 1/3 do caminho entre o mínimo e o máximo:
>
> | Pessoa | Aula (mín. 18, máx. 48) | Código (mín. 25, máx. 40) |
> |---|---|---|
> | Ana | `(18 − 18) / 30 = 0` | `(25 − 25) / 15 = 0` |
> | Eric(k) | `(28 − 18) / 30 = 0.333…` | `(30 − 25) / 15 = 0.333…` |
> | Carlos | `(48 − 18) / 30 = 1` | `(40 − 25) / 15 = 1` |
>
> O código não diz por que as idades mudaram; como o vetor normalizado é o mesmo, a troca não altera o treino.
>
> **📁 No código.** Essa técnica se chama **normalização min-max**. Ela deixa a idade na mesma escala (0 a 1) que os valores one-hot, para que um número grande (40) não domine o cálculo dos neurônios. Atenção: a normalização e o one-hot foram calculados **à mão** e escritos fixos no código. Uma evolução natural seria uma função `encodePessoa({ idade, cor, localizacao })` que calculasse o mínimo e o máximo e montasse o one-hot a partir dos dados brutos, usada tanto no treino quanto na predição. Isso garantiria que os dois sigam exatamente o mesmo padrão e evitaria a inconsistência descrita na Aula 010205, Seção 1.

### Seção 3: Anatomia de uma Rede Neural e Camadas de Processamento

Uma rede neural opera como um grafo de operações matemáticas interconectadas divididas em três camadas principais:

- **Camada de Entrada (Input Layer):** Recebe os atributos do tensor normalizado (idade, cor, localização).
- **Camadas Ocultas (Hidden Layers):** Compostas por neurônios (mini-calculadoras matemáticas) que combinam entradas, ponderam pesos e filtram saídas com funções de ativação.
- **Camada de Saída (Output Layer):** Transforma os resultados aprendidos em uma distribuição de probabilidades para cada categoria possível (ex.: 78% Premium, 12% Medium, 10% Basic).

> **📁 No código.** A rede do `exemplo-00` tem exatamente essas três partes, criadas em [index.js:18-24](../index.js#L18-L24):
>
> | Camada | Configuração | Papel |
> |---|---|---|
> | Entrada | `inputShape: [7]` (declarada na primeira camada densa) | Recebe o vetor de 7 números |
> | Oculta | `dense`, `units: 80`, `activation: 'relu'` | Aprende combinações entre as características |
> | Saída | `dense`, `units: 3`, `activation: 'softmax'` | Um neurônio por categoria; devolve 3 probabilidades que somam 1 (100%) |
>
> No TensorFlow.js a camada de entrada não é criada separadamente: ela é definida pelo `inputShape` da primeira camada oculta.

O termo **Treinar a Rede** refere-se ao processo iterativo no qual o algoritmo compara suas respostas com os rótulos de treino e ajusta autonomamente os pesos internos dos neurônios para minimizar a taxa de erro.

> **📁 No código.** O treino fica na função `trainModel(inputXs, outputYs)` ([index.js:4-69](../index.js#L4-L69)), o núcleo do projeto:
>
> - **Parâmetros:** `inputXs` é um `tf.Tensor2D` `[n_amostras, 7]` com as características (aqui `[3, 7]`); `outputYs` é um `tf.Tensor2D` `[n_amostras, 3]` com os rótulos one-hot (aqui `[3, 3]`).
> - **Retorno:** `Promise<tf.Sequential>`, o modelo treinado. A função é `async` porque `model.fit` é assíncrono.
> - **Passos:** cria o modelo (`tf.sequential`), adiciona as duas camadas, compila (`model.compile`) e treina (`await model.fit`).
>
> Ela é chamada no nível superior do script, em [index.js:119](../index.js#L119). A "taxa de erro" que o treino tenta minimizar é a **loss**, explicada na Aula 010204, Seção 3.

---

## Aula 010204: Criando e Treinando uma Rede Neural do Zero com TensorFlow.js em Node.js

### Seção 1: Setup do Ambiente Node.js v22 LTS e Pacote @tensorflow/tfjs-node

A implementação da rede neural em backend é realizada no ambiente **Node.js v22 LTS** utilizando a biblioteca oficial **@tensorflow/tfjs-node** na versão fixa **4.22**. O pacote nativo compila vinculações diretas em C++ para acelerar as operações de matrizes e tensores.

> **📁 No código.**
>
> **Arquitetura: script único.** O projeto inteiro é [index.js](../index.js), um ES module executado de cima para baixo, sem servidor, interface, persistência nem separação em camadas. O código não justifica a escolha, mas provavelmente é porque se trata do exemplo introdutório: o aluno lê um arquivo do início ao fim e vê o processo inteiro de ML.
>
> **Estrutura de pastas:**
>
> ```
> exemplo-00/
> ├── index.js             → todo o código: dados, modelo, treino, predição e saída
> ├── package.json         → metadados, "type": "module", scripts e a dependência @tensorflow/tfjs-node
> ├── package-lock.json    → versões exatas de toda a árvore de dependências (instalação reproduzível)
> ├── EXEMPLO.MD           → análise do código
> └── aula/
>     ├── AULA.MD          → este documento
>     └── transcricao-aulas-modulo1-02.docx → resumo das aulas
> ```
>
> A pasta `node_modules/` é criada pelo `npm install` e ignorada pelo `.gitignore` de `modulo01/`. Não há outros arquivos de configuração (tsconfig, eslint, docker etc.).
>
> **Como executar:**
>
> ```bash
> cd modulo01/exemplo-00
> npm install   # baixa o TensorFlow.js e o binário nativo libtensorflow
> npm start     # roda index.js em modo watch (reexecuta ao salvar o arquivo)
> ```
>
> **Scripts do [package.json](../package.json#L7-L10):**
>
> | Script | Comando | Explicação |
> |---|---|---|
> | `start` | `node --no-warnings --watch index.js` | Executa o script com o Node |
> | `test` | `echo "Error: no test specified" && exit 1` | Placeholder padrão do `npm init`. Não há testes; sempre sai com código 1 |
>
> - `--no-warnings` suprime os avisos de processo do Node (por exemplo, de recurso experimental), deixando na saída só as probabilidades.
> - `--watch` observa `index.js` e reexecuta o script a cada salvamento. É ótimo para mudar dados ou hiperparâmetros e ver o resultado na hora. O processo não termina sozinho; use `Ctrl+C`. Existe desde o Node 18.11 e é estável a partir do Node 22, a versão usada na aula.
> - `"type": "module"` ([package.json:6](../package.json#L6)) trata os `.js` como ES modules, o que permite `import` e `await` no nível superior (*top-level await*, [index.js:119](../index.js#L119) e [index.js:137](../index.js#L137)).
> - `"main": "index.js"` é o ponto de entrada declarado, mas o `npm start` chama o arquivo diretamente. `license`, `keywords`, `author` e `description` são metadados do `npm init`, sem efeito na execução.
>
> **Pacotes.** A versão `"4.22"` no [package.json:15](../package.json#L15) aceita qualquer `4.22.x`; o `package-lock.json` fixa a **4.22.0**. O `tfjs-node` usa o backend nativo em C++ (libtensorflow), bem mais rápido que o JavaScript puro. Do pacote, o projeto usa `import tf` e, a partir dele, `tf.sequential`, `tf.layers.dense`, `model.add`, `model.compile`, `model.fit`, `model.predict`, `tf.tensor2d` e `Tensor.array()`. Ele traz estas dependências transitivas:
>
> | Pacote | Versão | Papel |
> |---|---|---|
> | `@tensorflow/tfjs` | 4.22.0 | Pacote "guarda-chuva" que reúne os módulos abaixo e é reexportado pelo `tfjs-node` |
> | `@tensorflow/tfjs-core` | 4.22.0 | Tensores e operações matemáticas (`tf.tensor2d`, `array()`) |
> | `@tensorflow/tfjs-layers` | 4.22.0 | API de alto nível inspirada no Keras: `sequential`, `layers.dense`, `compile`, `fit`, `predict` |
> | `@tensorflow/tfjs-backend-cpu` | 4.22.0 | Backend em JS puro. Não é o principal aqui, porque o Node usa o nativo |
> | `@tensorflow/tfjs-backend-webgl` | 4.22.0 | Backend de GPU para navegador. Não é usado em Node |
> | `@tensorflow/tfjs-converter` | 4.22.0 | Carrega modelos convertidos do TensorFlow/Keras em Python. Não é usado aqui |
> | `@tensorflow/tfjs-data` | 4.22.0 | Pipelines de dados (`tf.data`). Não é usado aqui |
> | `@mapbox/node-pre-gyp` | 1.0.9 | Na instalação, baixa o binário nativo pré-compilado da libtensorflow |
> | `adm-zip`, `https-proxy-agent`, `progress`, `rimraf` | 0.5.18, 2.2.4, 2.0.3, 2.7.1 | Script de instalação: extrair o arquivo, baixar via proxy, mostrar o progresso e limpar pastas |
> | `google-protobuf` | 3.21.4 | Serialização *Protocol Buffers* usada pelo TensorFlow |
> | `seedrandom` | 3.0.5 | Números aleatórios do TF.js (por exemplo, na inicialização dos pesos) |
> | `long` | 4.0.0 | Inteiros de 64 bits em JS, usado pelo núcleo do TF.js |
>
> O `package.json` não declara a versão do Node (campo `engines`); o Node 22 é uma recomendação da aula.

### Seção 2: Construção do Modelo Sequencial, Camada Oculta com 80 Neurônios e Ativação ReLU

O modelo é instanciado como uma rede sequencial através de **tf.sequential()**. A primeira camada densa adicionada possui a seguinte configuração:

- **Entrada (inputShape: [7]):** Sete características normalizadas (1 idade + 3 cores em One-Hot + 3 localizações em One-Hot).
- **Neurônios (units: 80):** 80 neurônios na camada oculta para permitir o aprendizado de padrões complexos a partir de um conjunto reduzido de dados de treino.
- **Ativação ReLU (activation: 'relu'):** A função de ativação ReLU (Rectified Linear Unit) atua como um filtro, mantendo valores positivos e descartando (zerando) resultados negativos inúteis.

> **📁 No código** ([index.js:5-18](../index.js#L5-L18)):
>
> ```js
> const model = tf.sequential()
> model.add(tf.layers.dense({ inputShape: [7], units: 80, activation: 'relu' }))
> ```
>
> - **`tf.sequential()`** cria um modelo vazio de camadas empilhadas: a saída de uma é a entrada da próxima.
> - **`dense`** (camada densa) liga cada neurônio a todas as entradas. É o tipo de camada mais simples.
> - **`inputShape: [7]`** precisa bater com o tamanho do vetor dos dados (1 idade + 3 cores + 3 cidades).
> - **ReLU** (*Rectified Linear Unit*, unidade linear retificada) calcula `max(0, x)`: zera os negativos e deixa os positivos passarem **sem limite superior** (quem produz valores entre 0 e 1 é o softmax da saída). O comentário em [index.js:14-17](../index.js#L14-L17) a descreve como um filtro que "deixa somente os dados interessantes seguirem viagem". É a ativação padrão de camadas ocultas porque é barata de calcular e evita que o gradiente "morra".
> - **Sobre os 80 neurônios:** o comentário em [index.js:10-12](../index.js#L10-L12) diz "coloquei tudo isso, pq tem pouca base de treino" e lembra que mais neurônios dão mais capacidade e exigem mais processamento. Com apenas 3 amostras, porém, 80 é bastante: o modelo tende a **decorar** os exemplos (*overfitting*, ou sobreajuste). Para a aula funciona; num caso real seria preciso muito mais dados, como lembra o comentário "quanto mais dado melhor!" em [index.js:116-118](../index.js#L116-L118).
> - **Para experimentar:** troque `units: 80` por um valor menor (por exemplo, `8`) e compare as probabilidades com `npm start` rodando.

### Seção 3: Camada de Saída com Softmax, Otimizador Adam e Loss Categorical Crossentropy

A camada final de saída possui **units: 3** com ativação **Softmax**, que converte a saída bruta em uma distribuição de probabilidades somando 100%.

> **📁 No código** ([index.js:20-24](../index.js#L20-L24)): `model.add(tf.layers.dense({ units: 3, activation: 'softmax' }))`. Há um neurônio por categoria, na mesma ordem de `labelsNomes` (`[premium, medium, basic]`), então `units: 3` precisa bater com o tamanho desse array. A camada não precisa de `inputShape`: o TF.js deduz pela camada anterior (80).

A compilação da rede (**model.compile()**) utiliza o otimizador **Adam (Adaptive Moment Estimation)** para ajuste dinâmico dos pesos, e a função de perda **categoricalCrossentropy**, que é o padrão ideal para problemas de classificação em que apenas uma categoria é correta por amostra.

> **📁 No código** ([index.js:43-47](../index.js#L43-L47)):
>
> ```js
> model.compile({
>     optimizer: 'adam',
>     loss: 'categoricalCrossentropy',
>     metrics: ['accuracy']
> })
> ```
>
> - **Adam** (*Adaptive Moment Estimation*, estimativa adaptativa de momentos): o comentário em [index.js:27-30](../index.js#L27-L30) o compara a "um treinador pessoal moderno". Ele adapta sozinho a taxa de aprendizado de cada peso com base no histórico dos gradientes. É usado com os parâmetros padrão (taxa de aprendizado 0,001 no TF.js), provavelmente porque funciona bem sem ajuste fino.
> - **categoricalCrossentropy** (entropia cruzada categórica): compara as probabilidades previstas com a resposta certa em one-hot; para o Erick, sempre `[1, 0, 0]`. Quanto mais longe a previsão, maior o erro. É a escolha padrão quando há várias classes, rótulos one-hot e saída softmax. Exemplos clássicos citados no comentário ([index.js:32-41](../index.js#L32-L41)): classificação de imagens, recomendação e categorização de usuários.
> - **`metrics: ['accuracy']`** não aparece no resumo da aula: além da loss, o TF.js calcula a acurácia (fração de acertos). Como o log está desligado (`verbose: 0`), ela não aparece na tela.

O treinamento é disparado via **model.fit()** configurado com **epochs: 100** e **shuffle: true** (embaralhando os dados para evitar vícios/biases). A cada época, a taxa de perda (loss) é monitorada, caindo gradualmente de 1.0 (100% de erro) para valores próximos de 0.1, confirmando o aprendizado da rede.

> **📁 No código** ([index.js:49-66](../index.js#L49-L66)):
>
> | Valor | Significado |
> |---|---|
> | `verbose: 0` | Desliga o log de progresso interno do `fit` |
> | `epochs: 100` | O modelo percorre a base inteira 100 vezes. O código não explica o número; provavelmente é um valor redondo suficiente para a loss cair bastante numa base de 3 linhas, em frações de segundo |
> | `shuffle: true` | Embaralha as amostras a cada época, para a rede não aprender um viés ligado à ordem dos dados |
> | `callbacks: {}` | Funções chamadas durante o treino; hoje o objeto está vazio |
>
> **🔄 Na versão final do código.** Na aula a loss foi acompanhada época a época, mas no estado final o callback `onEpochEnd` está comentado ([index.js:61-63](../index.js#L61-L63)) e, com `verbose: 0`, nada é impresso durante o treino. O comentário em [index.js:50](../index.js#L50) ("usa só callback") mostra a intenção original. Para repetir a demonstração, descomente as três linhas:
>
> ```js
> onEpochEnd: (epoch, log) => console.log(
>     `Epoch: ${epoch}: loss = ${log.loss}`
> )
> ```
>
> Um detalhe sobre o texto da aula: a loss **não é uma porcentagem de erro**. Com 3 classes e pesos aleatórios, a entropia cruzada começa por volta de `ln(3) ≈ 1.1`, e "loss próxima de 0" significa que a rede dá probabilidade quase 1 à classe certa. Há ainda um erro de digitação no comentário de [index.js:51](../index.js#L51): "veses" em vez de "vezes".

---

## Aula 010205: Predição com Dados Inéditos, Avaliação de Probabilidades e Conclusão

### Seção 1: Execução de Inferência/Predição com Novos Usuários (Usuário Zé)

Após o encerramento do treinamento do modelo, realiza-se a prova real enviando um dado inédito que jamais foi apresentado à rede durante a fase de treino: o perfil do usuário **Zé** (com idade, cor e localização específicas).

> **📁 No código** ([index.js:121-135](../index.js#L121-L135)): o Zé é `{ nome: 'zé', idade: 28, cor: 'verde', localizacao: "Curitiba" }`. Esse objeto é só ilustrativo, porque o código não o usa: quem vai para a rede é o vetor `pessoaTensorNormalizado`, montado à mão. A idade é normalizada **com o mesmo mínimo e máximo do treino** (25 e 40): `(28 − 25) / (40 − 25) = 0.2`. Reaproveitar a escala do treino é obrigatório; com outra escala, a rede receberia números que não conhece e a previsão perderia o sentido.
>
> **⚠️** No estado final, o objeto `pessoa` diz *verde* e *Curitiba*, mas o vetor que vai para a rede marca **azul** (posição 2) e **Rio** (posição 6):
>
> ```js
> [0.2, 1, 0, 0, 0, 1, 0]   // o que está no código: idade 0.2, azul, Rio
> ```
>
> Ou seja, o modelo recebe alguém de 28 anos, azul, do Rio, e não o Zé descrito no objeto. O vetor não corresponde nem à primeira demonstração (verde, Curitiba) nem à segunda (azul, São Paulo). Provavelmente sobrou de algum experimento, mas o código não permite confirmar. Para reproduzir esta parte da aula, use:
>
> ```js
> [0.2, 0, 0, 1, 0, 0, 1]   // idade 0.2, verde, Curitiba
> ```

A chamada ao método **model.predict()** processa a entrada inédita através dos pesos otimizados da rede e retorna a probabilidade estimada para cada categoria (Basic, Medium e Premium). Na primeira inferência para o perfil com localização em Curitiba e cor verde, a rede aponta 82% de probabilidade de o usuário pertencer à categoria **Basic**.

> **📁 No código.** A inferência fica na função `predict(model, pessoa)` ([index.js:71-79](../index.js#L71-L79)):
>
> 1. `tf.tensor2d(pessoa)` converte o array JS em um tensor `[1, 7]` (um "lote" com uma linha).
> 2. `model.predict(tfInput)` devolve um tensor `[1, 3]` com as probabilidades do softmax.
> 3. `await pred.array()` traz os valores de volta para um array JS.
> 4. `predArray[0].map(...)` pega só a primeira linha e devolve `[{ prob, index }, ...]`. O `index` liga cada probabilidade ao nome em `labelsNomes`.
>
> O nome do parâmetro `pessoa` sugere um objeto, mas o que chega é o vetor já normalizado, no formato `[[v1, ..., v7]]`. Como a função usa só `predArray[0]`, se várias linhas forem passadas as demais são ignoradas.
>
> Depois, o bloco principal ([index.js:137-142](../index.js#L137-L142)) faz o pós-processamento:
>
> - `.sort((a, b) => b.prob - a.prob)` ordena da maior para a menor probabilidade;
> - `.map(...)` converte para porcentagem (`* 100`) com 2 casas (`toFixed(2)`) e coloca o nome da classe;
> - `.join('\n')` e `console.log` imprimem uma classe por linha.
>
> Com o vetor de Curitiba + verde, a saída tem este formato (valores ilustrativos; a aula citou 82% para basic):
>
> ```
> basic (8x.xx%)
> premium (x.xx%)
> medium (x.xx%)
> ```
>
> Os números exatos mudam a cada execução, porque os pesos iniciais são aleatórios e o `shuffle` embaralha os dados. O resultado faz sentido: verde + Curitiba é o perfil do **Carlos**, que é `basic`.
>
> Dois detalhes técnicos:
> - **Tensores não liberados:** `inputXs`, `outputYs`, `tfInput` e `pred` nunca são descartados com `dispose()` ou `tf.tidy()`. Num script que roda uma vez isso não importa, mas num serviço de longa duração vazaria memória.
> - **`.sort()` altera o array original** devolvido por `predict`. Aqui não faz diferença, mas vale saber.

### Seção 2: Alteração Dinâmica de Atributos e Reavaliação de Confiança

Ao alterar dinamicamente os parâmetros do usuário Zé — modificando a localização de Curitiba para São Paulo e a cor preferida para azul —, a distribuição de probabilidades da rede reage imediatamente:

> **📁 No código.** Para repetir o experimento, troque o vetor do Zé em [index.js:125-135](../index.js#L125-L135) por:
>
> ```js
> [0.2, 1, 0, 0, 1, 0, 0]   // idade 0.2, azul, São Paulo
> ```
>
> Com o `npm start` rodando em modo `--watch`, basta salvar o arquivo: o script treina e prevê de novo na hora. Para manter o código coerente, atualize também o objeto `pessoa` da linha 121.

A probabilidade para a categoria **Premium** sobe para mais de 90%, pois os novos atributos aproximam o perfil das características de treino do usuário Eric (categoria Premium em São Paulo). Caso se submeta um perfil com atributos conflitantes ou nunca vistos, a rede distribui probabilidades equilibradas (ex.: 33% para cada classe), demonstrando incerteza probabilística por falta de amostras.

> **📁 No código.** Esse comportamento confirma o que foi dito sobre a base mínima: com 3 amostras, a rede basicamente **decora** cada pessoa e classifica o Zé pela semelhança com quem ele mais se parece. Azul + São Paulo leva ao Erick (premium); verde + Curitiba, ao Carlos (basic). Combinações que misturam características de pessoas diferentes, como o vetor azul + Rio que está hoje no código (cor do Erick, cidade da Ana), deixam a rede sem um "vizinho" claro, e as probabilidades tendem a se dividir. Rodar o código como está é, portanto, uma boa forma de observar esse caso.

### Seção 3: Conclusão do Módulo 1 e Próximos Passos

A conclusão das aulas do Módulo 1 — Aula 2 consolida o entendimento completo sobre a construção e o treinamento de redes neurais do zero em JavaScript e Node.js. Demonstrou-se como desmistificar a Inteligência Artificial, coletar e rotular dados, converter informações em tensores normalizados, criar camadas ocultas e realizar inferências probabilísticas em tempo real.

Essa base conceitual e prática capacita o desenvolvedor a entender o funcionamento interno de modelos mais complexos e evoluir para a construção de sistemas de recomendação inteligentes e wrappers de produtos baseados em inteligência artificial nos módulos seguintes.

> **📁 Resumo do projeto `exemplo-00`:**
>
> | Etapa | Onde no código | Conceito da aula |
> |---|---|---|
> | Dados brutos (didático) | objetos `pessoas` comentados ([index.js:80-93](../index.js#L80-L93)) | Dados rotulados (010201), tensores (010203) |
> | Preparar os dados | `tensorPessoasNormalizado`, `labelsNomes`, `tensorLabels` ([index.js:95-110](../index.js#L95-L110)) | One-hot e normalização min-max (010203) |
> | Converter em tensores | `tf.tensor2d` → `inputXs` `[3, 7]`, `outputYs` `[3, 3]` ([index.js:112-114](../index.js#L112-L114)) | Tensores (010203) |
> | Montar o modelo | `tf.sequential` + 2 camadas `dense` ([index.js:5-24](../index.js#L5-L24)) | Camadas, ReLU e softmax (010203 e 010204) |
> | Compilar | `model.compile` ([index.js:43-47](../index.js#L43-L47)) | Adam e categoricalCrossentropy (010204) |
> | Treinar | `model.fit` ([index.js:53-66](../index.js#L53-L66)), chamado em [index.js:119](../index.js#L119) | Épocas, shuffle e loss (010204) |
> | Normalizar o dado novo | `pessoaTensorNormalizado` ([index.js:121-135](../index.js#L121-L135)) | Mesma escala do treino (010203 e 010205) |
> | Prever | `predict` ([index.js:71-79](../index.js#L71-L79)) | Inferência com dado inédito (010205) |
> | Exibir o resultado | `sort` + `map` + `console.log` ([index.js:137-142](../index.js#L137-L142)) | Distribuição de probabilidades (010205) |
>
> O próximo exemplo, `exemplo-01-ecommerce-recomendations`, leva essas mesmas ideias para um **sistema de recomendação** no navegador, com o treino rodando num Web Worker.
