# Análise do projeto `exemplo-00`

## 1. O que o projeto faz

É um exemplo didático de **classificação com rede neural** em Node.js usando TensorFlow.js. Todo o código está em um único script, [index.js](index.js), que:

1. Monta uma base de treino com 3 pessoas (Erick, Ana e Carlos). Cada pessoa é descrita por idade, cor favorita e cidade, e essas informações já estão convertidas em números (idade normalizada e cor e cidade em *one-hot*).
2. Associa cada pessoa a uma categoria: **premium**, **medium** ou **basic**.
3. Cria e treina uma rede neural pequena (2 camadas densas) com esses dados.
4. Pede a classificação de uma pessoa nova ("zé", 28 anos) e imprime no terminal a probabilidade de cada categoria, da maior para a menor, no formato:

   ```
   <categoria> (xx.xx%)
   <categoria> (xx.xx%)
   <categoria> (xx.xx%)
   ```

O valor exato das porcentagens muda a cada execução, porque os pesos iniciais da rede são aleatórios e o `shuffle` embaralha os dados.

O objetivo é mostrar o fluxo básico de **aprendizado supervisionado** (o modelo aprende com exemplos que já trazem a resposta certa):

```
dados brutos → números (normalização + one-hot) → tensores → modelo → compile → fit (treino) → predict (inferência) → formatação da saída
```

### Como executar

```bash
cd modulo01/exemplo-00
npm install   # baixa o TensorFlow.js e o binário nativo libtensorflow
npm start     # roda index.js em modo watch (reexecuta ao salvar o arquivo)
```

É preciso um Node.js com suporte a `--watch` (estável a partir do Node 22; existe desde o 18.11) e a top-level `await` em ES modules.

## 2. Arquitetura e por que foi escolhida

### Arquitetura da aplicação: script único

O projeto é um **script único** em ES module (`"type": "module"` no [package.json](package.json)), executado de cima para baixo, com `await` no nível superior (top-level await, [index.js:119](index.js#L119) e [index.js:137](index.js#L137)). Não há servidor, interface, persistência nem separação em camadas.

Por que: o próprio código não justifica a escolha, mas provavelmente é porque se trata do exemplo introdutório do curso. O aluno lê um arquivo do início ao fim e vê o processo inteiro de ML sem precisar navegar entre módulos. O `"type": "module"` é o que permite usar `import` e `await` fora de funções.

### Arquitetura do modelo de ML

O modelo é um `tf.sequential()`: as camadas são empilhadas em sequência, e a saída de uma vira a entrada da próxima.

| # | Camada | Configuração | Papel |
|---|---|---|---|
| 1 | Densa (entrada + oculta) | `inputShape: [7]`, `units: 80`, `activation: 'relu'` | Recebe o vetor de 7 números e aprende combinações entre as características |
| 2 | Densa (saída) | `units: 3`, `activation: 'softmax'` | Um neurônio por categoria; devolve 3 probabilidades que somam 1 |

Explicação de cada escolha:

- **Entrada com 7 posições:** `[idade_normalizada, azul, vermelho, verde, São Paulo, Rio, Curitiba]`. São 1 número para a idade, 3 para cores e 3 para cidades. A idade usa normalização *min-max* (fica entre 0 e 1). Cor e cidade são categorias sem ordem natural, então usam *one-hot encoding*: uma posição por valor possível, com `1` na posição verdadeira e `0` nas outras. Assim a rede não "acha" que verde (3) é maior que azul (1).
- **Camada densa (dense):** cada neurônio se conecta a todas as entradas. É o tipo de camada mais simples e o ponto de partida de qualquer rede.
- **80 neurônios:** o comentário em [index.js:10](index.js#L10) diz "coloquei tudo isso, pq tem pouca base de treino" e lembra que mais neurônios significam mais capacidade de aprender padrões complexos e mais processamento. Na prática, para 3 amostras, 80 neurônios é muito: o modelo tende a apenas decorar os exemplos (*overfitting*, ou sobreajuste).
- **ReLU** (*Rectified Linear Unit*, unidade linear retificada): calcula `max(0, x)`. Valores positivos passam como estão e valores negativos viram zero. O comentário a descreve como um "filtro" que deixa seguir só os sinais positivos. É a ativação padrão de camadas ocultas porque é barata de calcular e evita que o gradiente "morra" em redes rasas.
- **Softmax:** transforma os 3 valores de saída em probabilidades entre 0 e 1 que somam 1. É a ativação típica da última camada em classificação com várias classes em que só uma é a correta.
- **Otimizador `adam`** (*Adaptive Moment Estimation*, estimativa adaptativa de momentos): é o algoritmo que ajusta os pesos a cada passo do treino. Ele adapta sozinho a taxa de aprendizado de cada peso com base no histórico dos gradientes. O comentário o compara a "um treinador pessoal moderno". Foi usado com os parâmetros padrão (taxa de aprendizado 0,001 no TF.js), provavelmente porque funciona bem sem ajuste fino.
- **Loss `categoricalCrossentropy`** (entropia cruzada categórica): mede a distância entre as probabilidades previstas e o rótulo correto em one-hot (por exemplo, `premium = [1, 0, 0]`). Quanto mais longe da resposta certa, maior o erro. É a loss padrão quando há várias classes, os rótulos estão em one-hot e a saída usa softmax.
- **`metrics: ['accuracy']`:** além da loss, o TF.js calcula a acurácia (fração de acertos). Como o log está desligado (`verbose: 0`), essa métrica não aparece na tela.
- **`epochs: 100`:** o modelo percorre a base inteira 100 vezes. O motivo do número não está no código. Provavelmente é um valor redondo suficiente para a loss cair bastante numa base de 3 linhas, rodando em frações de segundo.
- **`shuffle: true`:** embaralha a ordem das amostras a cada época para o modelo não aprender um viés de sequência.

## 3. Pacotes utilizados

Dependência declarada em [package.json](package.json):

| Pacote | Versão | Para que serve | O que o projeto usa de fato |
|---|---|---|---|
| `@tensorflow/tfjs-node` | `4.22` (instalada 4.22.0) | TensorFlow.js com backend nativo em C++ (libtensorflow) para Node.js. É bem mais rápido que o backend em JavaScript puro | `import tf` (export default) e, a partir dele: `tf.sequential`, `tf.layers.dense`, `model.add`, `model.compile`, `model.fit`, `model.predict`, `tf.tensor2d`, `Tensor.array()` |

A versão `"4.22"` no `package.json` aceita qualquer `4.22.x`. O [package-lock.json](package-lock.json) fixa a 4.22.0.

Dependências transitivas relevantes (versões do lockfile):

| Pacote | Versão | Papel no funcionamento |
|---|---|---|
| `@tensorflow/tfjs` | 4.22.0 | Pacote "guarda-chuva" que reúne os módulos abaixo e é reexportado pelo `tfjs-node` |
| `@tensorflow/tfjs-core` | 4.22.0 | Tensores e operações matemáticas (`tf.tensor2d`, `array()`) |
| `@tensorflow/tfjs-layers` | 4.22.0 | API de alto nível inspirada no Keras: `sequential`, `layers.dense`, `compile`, `fit`, `predict` |
| `@tensorflow/tfjs-backend-cpu` | 4.22.0 | Backend em JS puro. Não é o principal aqui, porque o Node usa o backend nativo |
| `@tensorflow/tfjs-backend-webgl` | 4.22.0 | Backend de GPU para navegador. Não é usado em Node |
| `@tensorflow/tfjs-converter` | 4.22.0 | Carrega modelos convertidos do TensorFlow/Keras em Python. Não é usado aqui |
| `@tensorflow/tfjs-data` | 4.22.0 | Pipelines de dados (`tf.data`). Não é usado aqui |
| `@mapbox/node-pre-gyp` | 1.0.9 | Na instalação, baixa o binário nativo pré-compilado da libtensorflow |
| `adm-zip`, `https-proxy-agent`, `progress`, `rimraf` | 0.5.18, 2.2.4, 2.0.3, 2.7.1 | Script de instalação do `tfjs-node`: extrair o arquivo, baixar via proxy, mostrar o progresso e limpar pastas |
| `google-protobuf` | 3.21.4 | Serialização *Protocol Buffers* usada pelo TensorFlow |
| `seedrandom` | 3.0.5 | Gerador de números aleatórios usado pelo TF.js (por exemplo, na inicialização dos pesos) |
| `long` | 4.0.0 | Inteiros de 64 bits em JS, usado pelo núcleo do TF.js |

## 4. Scripts e configuração

### Scripts do [package.json](package.json)

| Script | Comando | Explicação |
|---|---|---|
| `start` | `node --no-warnings --watch index.js` | Executa o script com o Node |
| `test` | `echo "Error: no test specified" && exit 1` | Placeholder padrão do `npm init`. Não há testes; sempre sai com código 1 |

Flags do `start`:

- `--no-warnings`: suprime os avisos de processo do Node (por exemplo, avisos de recurso experimental). Provavelmente serve para deixar a saída limpa, com só as probabilidades.
- `--watch`: observa `index.js` (e os arquivos importados) e reexecuta o script a cada salvamento. É útil na aula para mudar dados ou hiperparâmetros e ver o resultado na hora. O processo não termina sozinho; use `Ctrl+C`.
- `index.js`: o arquivo de entrada.

### Outros campos do `package.json`

- `"type": "module"`: trata os `.js` como ES modules, o que permite `import` e top-level `await`.
- `"main": "index.js"`: ponto de entrada declarado (não é usado pelo `npm start`, que chama o arquivo diretamente).
- `"license": "ISC"`, `"keywords"`, `"author"`, `"description"`: metadados padrão do `npm init`, sem efeito na execução.

Não há outros arquivos de configuração (tsconfig, eslint, docker etc.) no projeto.

## 5. Estrutura de pastas e arquivos

```
exemplo-00/
├── index.js                 → todo o código: dados, modelo, treino, predição e saída
├── package.json             → metadados, "type": "module", scripts e a dependência @tensorflow/tfjs-node
├── package-lock.json        → versões exatas de toda a árvore de dependências (instalação reproduzível)
├── EXEMPLO.MD               → este documento
└── aula/
    ├── AULA.MD              → resumo estruturado das aulas 010201 a 010205, com links para este projeto
    └── transcricao-aulas-modulo1-02.docx → transcrição das aulas (binário, não analisado aqui)
```

A pasta `node_modules/` é criada pelo `npm install` e ignorada pelo `.gitignore` de `modulo01/`.

## 6. Funções, em ordem de relevância

Todo o código está em [index.js](index.js). Há duas funções declaradas e três blocos de nível superior.

### 6.1 `trainModel(inputXs, outputYs)` — [index.js:4-69](index.js#L4-L69)

É o núcleo do projeto: cria, configura e treina a rede.

- **Parâmetros:**
  - `inputXs`: `tf.Tensor2D` de formato `[n_amostras, 7]` com as características (aqui `[3, 7]`).
  - `outputYs`: `tf.Tensor2D` de formato `[n_amostras, 3]` com os rótulos em one-hot (aqui `[3, 3]`).
- **Retorno:** `Promise<tf.Sequential>`, o modelo treinado (a função é `async` porque `model.fit` é assíncrono).
- **Passos:**
  1. `tf.sequential()` cria um modelo vazio.
  2. `model.add(tf.layers.dense({ inputShape: [7], units: 80, activation: 'relu' }))` adiciona a camada oculta.
  3. `model.add(tf.layers.dense({ units: 3, activation: 'softmax' }))` adiciona a camada de saída. Não precisa de `inputShape`, porque o TF.js deduz pela camada anterior (80).
  4. `model.compile({ optimizer: 'adam', loss: 'categoricalCrossentropy', metrics: ['accuracy'] })` define como o modelo aprende e mede o erro.
  5. `await model.fit(inputXs, outputYs, { verbose: 0, epochs: 100, shuffle: true, callbacks: {} })` faz o treino.
- **Siglas:**
  - **ReLU**: *Rectified Linear Unit* (unidade linear retificada).
  - **Adam**: *Adaptive Moment Estimation* (estimativa adaptativa de momentos).
- **Valores hardcoded:**

| Valor | Onde | Significado e motivo provável |
|---|---|---|
| `7` | `inputShape: [7]` | Tamanho do vetor de entrada: 1 idade + 3 cores + 3 cidades. Precisa bater com os dados |
| `80` | `units: 80` | Neurônios da camada oculta. Segundo o comentário, foi escolhido alto por causa da base pequena; é arbitrário e grande demais para 3 amostras |
| `3` | `units: 3` | Uma saída por categoria (premium, medium, basic). Precisa bater com o tamanho de `labelsNomes` |
| `0` | `verbose: 0` | Desliga o log de progresso do `fit`. O comentário diz que a ideia é usar só o callback |
| `100` | `epochs: 100` | Quantas vezes a base inteira é percorrida. Valor redondo, suficiente para uma base minúscula |
| `true` | `shuffle: true` | Embaralha as amostras a cada época, para evitar viés de ordem |

- **Callback comentado:** `onEpochEnd` ([index.js:61-63](index.js#L61-L63)) imprimiria a loss de cada época. Descomente para ver a loss caindo durante o treino. Hoje o objeto `callbacks` está vazio.

### 6.2 `predict(model, pessoa)` — [index.js:71-79](index.js#L71-L79)

Faz a inferência (predição) com o modelo treinado.

- **Parâmetros:**
  - `model`: o modelo retornado por `trainModel`.
  - `pessoa`: matriz JS no formato `[[v1, ..., v7]]`, ou seja, um "lote" com uma linha. O nome sugere um objeto, mas o que chega é o vetor já normalizado.
- **Retorno:** `Promise<Array<{ prob: number, index: number }>>`, com 3 itens. `prob` é a probabilidade da classe e `index` é a posição dela, usada depois para buscar o nome em `labelsNomes`.
- **Passos:**
  1. `tf.tensor2d(pessoa)` converte o array JS em tensor `[1, 7]`.
  2. `model.predict(tfInput)` devolve um tensor `[1, 3]` com as probabilidades do softmax.
  3. `await pred.array()` traz os valores de volta para um array JS.
  4. `predArray[0].map(...)` pega só a primeira (e única) linha e associa cada probabilidade ao seu índice.
- **Valor hardcoded:** `predArray[0]` assume uma pessoa por chamada. Se mais linhas forem passadas, as demais são ignoradas.

### 6.3 Dados de treino — [index.js:95-114](index.js#L95-L114)

Não é uma função, mas define o que o modelo aprende.

- `tensorPessoasNormalizado`: 3 vetores de 7 posições, na ordem `[idade_normalizada, azul, vermelho, verde, São Paulo, Rio, Curitiba]`.

| Pessoa | Idade original | Idade normalizada | Cor | Cidade | Categoria |
|---|---|---|---|---|---|
| Erick | 30 | `0.33` | azul | São Paulo | premium |
| Ana | 25 | `0` | vermelho | Rio | medium |
| Carlos | 40 | `1` | verde | Curitiba | basic |

- **Normalização min-max:** `(idade − mínimo) / (máximo − mínimo)`, com mínimo 25 (Ana) e máximo 40 (Carlos). Para o Erick, `(30 − 25) / (40 − 25) = 0.333…`, arredondado para `0.33`. Serve para deixar a idade na mesma escala (0 a 1) que os valores one-hot, evitando que um número grande domine o treino.
- `labelsNomes = ["premium", "medium", "basic"]`: a ordem das classes. O índice de cada nome corresponde à posição do `1` nos rótulos e ao neurônio de saída.
- `tensorLabels`: rótulos em one-hot (`[1,0,0]`, `[0,1,0]`, `[0,0,1]`).
- `inputXs = tf.tensor2d(tensorPessoasNormalizado)` e `outputYs = tf.tensor2d(tensorLabels)`: os dados convertidos em tensores 2D (matrizes) para o `fit`.

### 6.4 Execução principal: treino, nova pessoa e saída — [index.js:116-142](index.js#L116-L142)

1. `const model = await trainModel(inputXs, outputYs)`: treina o modelo.
2. Define `pessoa = { nome: 'zé', idade: 28, cor: 'verde', localizacao: "Curitiba" }`. Esse objeto é só ilustrativo; não é usado no código.
3. Monta `pessoaTensorNormalizado` à mão. A idade usa o mesmo min-max do treino: `(28 − 25) / (40 − 25) = 0.2`. Reaproveitar mínimo e máximo do treino é obrigatório para que a nova entrada fique na mesma escala que o modelo conhece.
4. `await predict(model, pessoaTensorNormalizado)`.
5. **Pós-processamento** ([index.js:138-142](index.js#L138-L142)):
   - `.sort((a, b) => b.prob - a.prob)`: ordena da maior para a menor probabilidade.
   - `.map(p => \`${labelsNomes[p.index]} (${(p.prob * 100).toFixed(2)}%)\`)`: converte para porcentagem (`* 100`) com 2 casas decimais (`toFixed(2)`) e coloca o nome da classe.
   - `.join('\n')` e `console.log(results)`: imprime uma classe por linha.

**Atenção, divergência no código:** o objeto `pessoa` diz `cor: 'verde'` e `localizacao: "Curitiba"`, mas o vetor em [index.js:125-135](index.js#L125-L135) está com `1` em **azul** (posição 2) e em **Rio** (posição 6). O modelo recebe, portanto, alguém de 28 anos, azul, do Rio, e não verde de Curitiba. Para refletir o objeto, o vetor deveria ser `[0.2, 0, 0, 1, 0, 0, 1]`. Não dá para saber, pelo código, se a troca foi intencional (para testar o modelo com outra combinação) ou um engano; os comentários ao lado de cada posição só descrevem as colunas.

### 6.5 Comentários de referência — [index.js:80-93](index.js#L80-L93)

Blocos comentados, apenas didáticos. Mostram o array original `pessoas` (objetos com nome, idade, cor e cidade) e o array equivalente `tensorPessoas`, para deixar claro como dados "humanos" viram números. Não são executados.

### Observações para o aluno

- **Base mínima:** com 3 amostras o modelo só memoriza os exemplos. Os resultados servem para entender o fluxo, não para tirar conclusões.
- **Normalização manual:** os vetores estão fixos no código. Uma evolução natural seria uma função `encodePessoa({ idade, cor, localizacao })` que calcule o min-max e o one-hot a partir dos dados brutos e seja usada tanto no treino quanto na predição. Isso também evitaria a divergência descrita em 6.4.
- **Memória dos tensores:** `inputXs`, `outputYs`, `tfInput` e `pred` não são liberados com `dispose()` ou `tf.tidy()`. Num script que roda uma vez não há problema, mas em um serviço de longa duração isso vazaria memória.
- **`.sort()` altera o array original** devolvido por `predict`. Aqui não faz diferença.
- Pequeno erro de digitação no comentário de [index.js:51](index.js#L51): "veses" em vez de "vezes".
