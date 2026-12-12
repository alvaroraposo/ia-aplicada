# Análise do projeto `exemplo00`

## 1. O que o projeto faz

É um exemplo didático de **classificação com rede neural** em Node.js usando TensorFlow.js. O script:

1. Usa como base de treino 3 pessoas (Erick, Ana, Carlos). Cada uma é descrita por idade, cor favorita e cidade.
2. Liga cada pessoa a uma categoria: **premium**, **medium** ou **basic**.
3. Treina uma rede neural pequena com esses dados.
4. Pede a classificação de uma pessoa nova (José, 28 anos, verde, Curitiba) e mostra no terminal a probabilidade de cada categoria, da maior para a menor. Por exemplo:

   ```
   basic (9x.xx%)
   premium (x.xx%)
   medium (x.xx%)
   ```

O objetivo é ensinar o fluxo básico de machine learning supervisionado: **preparar os dados → montar o modelo → compilar → treinar → prever**.

### Como executar

```bash
npm install   # baixa o TensorFlow.js e o binário nativo do libtensorflow
npm start     # executa index.js em modo watch
```

## 2. Arquitetura e por que foi escolhida

**Arquitetura da aplicação:** um único script ES Module ([index.js](index.js)), executado de cima para baixo, com `await` no nível superior. Não há camadas, servidor nem persistência. Para um exemplo de aula isso faz sentido: o aluno lê o arquivo do início ao fim e vê o processo inteiro, sem precisar navegar entre arquivos.

**Arquitetura da rede neural:** um modelo `tf.sequential()`, ou seja, camadas empilhadas em sequência.

| Camada | Configuração | Função |
|---|---|---|
| Entrada + oculta | `dense`, `inputShape: [7]`, 80 neurônios, `relu` | Recebe o vetor de 7 posições e aprende combinações entre as características |
| Saída | `dense`, 3 neurônios, `softmax` | Um neurônio por categoria. O softmax transforma as saídas em probabilidades que somam 1 |

- **Entrada de 7 posições:** `[idade_normalizada, azul, vermelho, verde, São Paulo, Rio, Curitiba]`. A idade passa por normalização *min-max*. Cor e cidade são variáveis categóricas e usam *one-hot encoding*, porque a rede só trabalha com números e não deve "achar" que existe uma ordem entre as categorias.
- **Otimizador `adam`:** ajusta a taxa de aprendizado sozinho e funciona bem sem precisar de configuração. É o padrão mais comum.
- **Loss `categoricalCrossentropy`:** é a função de erro indicada quando há várias classes, os rótulos estão em one-hot e a saída usa softmax.
- **`metrics: ["accuracy"]`:** acompanha a taxa de acertos durante o treino.
- **`epochs: 100`, `shuffle: true`:** o modelo percorre a base 100 vezes, embaralhando a ordem a cada passagem para não aprender um viés de sequência.

## 3. Pacotes utilizados

O único pacote declarado em [package.json](package.json) é este:

| Pacote | Para que serve |
|---|---|
| `@tensorflow/tfjs-node` (4.22) | TensorFlow.js com backend nativo em C++ (libtensorflow) para Node. É bem mais rápido que o backend em JavaScript puro. Fornece tensores, camadas, otimizadores e treino |

As principais dependências que ele traz junto (veja em [package-lock.json](package-lock.json)):

| Pacote | Papel |
|---|---|
| `@tensorflow/tfjs` | Pacote "guarda-chuva" que reúne os módulos abaixo |
| `@tensorflow/tfjs-core` | Tensores e operações matemáticas de baixo nível |
| `@tensorflow/tfjs-layers` | API de alto nível estilo Keras (`sequential`, `layers.dense`, `compile`, `fit`) |
| `@tensorflow/tfjs-backend-cpu` / `-webgl` | Backends alternativos (CPU em JS e GPU no navegador). Aqui não são usados, porque o Node usa o backend nativo |
| `@tensorflow/tfjs-converter` | Carrega modelos convertidos do TensorFlow/Keras em Python (não usado aqui) |
| `@tensorflow/tfjs-data` | Pipelines de dados e datasets (não usado aqui) |
| `@mapbox/node-pre-gyp`, `adm-zip`, `https-proxy-agent`, `progress`, `rimraf` | Usados na **instalação**: baixam e extraem o binário nativo do libtensorflow (`hasInstallScript: true`) |
| `google-protobuf` | Serialização usada pelo TensorFlow |

**Scripts:**

- `npm start` executa `node --no-warnings --watch index.js`. O `--watch` roda o script de novo sempre que o arquivo é salvo, e `--no-warnings` esconde os avisos do Node.
- `npm test` é o placeholder padrão do `npm init` e não faz nada.

## 4. Estrutura de pastas e arquivos

```
exemplo00/
├── index.js           → todo o código: dados, modelo, treino e predição
├── package.json       → metadados, "type": "module" (permite import/top-level await), scripts e dependência
├── package-lock.json  → versões exatas de toda a árvore de dependências (instalação reproduzível)
└── EXEMPLO.MD         → este documento
```

A pasta `node_modules` não fica no repositório e é criada por `npm install`. Não existem pastas de código separadas.

O projeto fica dentro de `ia-aplicada/modulo01/`, junto com outros exemplos do curso (`exemplo01-ecommerce-recomendations`, `exemplo-02`, `exemplo-10-ollama` etc.). Este é o exemplo introdutório.

## 5. Funções e blocos de `index.js`, por ordem de relevância

### 1º `trainModel(inputXs, outputYs)` — [index.js:3-66](index.js#L3-L66)

É o núcleo do projeto: cria, configura e treina a rede.

- **Recebe:** `inputXs`, um tensor 2D `[n_amostras, 7]` com as características, e `outputYs`, um tensor 2D `[n_amostras, 3]` com os rótulos em one-hot.
- **Faz:**
  1. Cria o modelo sequencial.
  2. Adiciona a camada densa de 80 neurônios com ReLU.
  3. Adiciona a camada de saída de 3 neurônios com softmax.
  4. Compila com Adam, entropia cruzada categórica e a métrica de acurácia.
  5. Treina com `model.fit` por 100 épocas, embaralhando os dados e sem log (`verbose: 0`). Há um callback `onEpochEnd` comentado que, se ativado, mostra a loss de cada época.
- **Retorna:** o modelo treinado.

### 2º `predict(model, pessoa)` — [index.js:68-79](index.js#L68-L79)

Faz a inferência com o modelo treinado.

- **Recebe:** o modelo e uma matriz JS `[[...7 valores]]`.
- **Faz:** converte a matriz em tensor (`tf.tensor2d`), chama `model.predict`, que devolve as 3 probabilidades, e traz o resultado de volta para JS com `await pred.array()`.
- **Retorna:** uma lista `[{prob, index}, ...]` só da **primeira** linha (`predArray[0]`). O `index` permite ligar cada probabilidade ao nome da categoria depois.

### 3º Bloco de dados de treino — [index.js:97-114](index.js#L97-L114)

Não é uma função, mas é essencial para o projeto:

- `tensorPessoasNormalizado`: as 3 amostras já normalizadas e codificadas.
- `labelsNomes`: a ordem das classes, `["premium", "medium", "basic"]`.
- `tensorLabels`: o rótulo one-hot de cada amostra.
- `inputXs` e `outputYs`: os mesmos dados convertidos em tensores para o treino.

### 4º Bloco de execução principal — [index.js:116-150](index.js#L116-L150)

- Chama `trainModel` para treinar.
- Define a nova pessoa (José) e o vetor normalizado dela. A idade é calculada à mão: `(28−25)/(40−25) = 0.2`.
- Chama `predict`.
- **Pós-processamento** ([index.js:145-148](index.js#L145-L148)): ordena da maior para a menor probabilidade, formata como `"categoria (xx.xx%)"` e imprime.

### 5º Comentários de referência — [index.js:81-93](index.js#L81-L93)

São só didáticos. Mostram os objetos originais (`pessoas`) e o vetor equivalente para explicar a transformação de dados brutos em números.

## 6. Observações técnicas

- **Normalização e encoding feitos à mão.** Os vetores estão fixos no código. Uma melhoria natural seria criar uma função `encodePessoa({idade, cor, localizacao})` que calcule min/max e one-hot a partir do array `pessoas`, aplicada tanto no treino quanto na predição.
- **Base de treino mínima.** Com 3 amostras, o modelo apenas decora os exemplos (*overfitting*). Os 80 neurônios são muitos para esse volume de dados. Para fins didáticos funciona, mas o "acerto" no José vem basicamente da semelhança com o Carlos (verde e Curitiba).
- **Comentário impreciso sobre ReLU** ([index.js:16](index.js#L16)). A ReLU não limita o resultado entre 0 e 1: ela retorna `max(0, x)`, ou seja, zera os negativos e mantém os positivos sem limite. Quem gera valores entre 0 e 1 é o softmax da camada de saída.
- **Comentário incompleto** ([index.js:41](index.js#L41)): `// metrics: quanto`.
- **Tensores não liberados.** `tfInput` e `pred` não são descartados (`dispose()` ou `tf.tidy`). Num script que roda uma vez isso não importa, mas em um serviço contínuo vazaria memória.
- **`.sort()` altera o array original** retornado por `predict`. Aqui não causa problema, mas vale saber.
