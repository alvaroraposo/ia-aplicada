---
name: gerar-aula
description: Gera o AULA.MD de um projeto de exemplo do curso. Copia o resumo da aula que está em um .docx na pasta aula/ do projeto e incorpora, em cada parágrafo correspondente, as informações do EXEMPLO.MD e do código final, para que a aula possa ser revista num documento só. Use quando o usuário pedir para criar ou atualizar o documento de aula de um exemplo.
argument-hint: <caminho relativo do projeto, ex.: modulo01/exemplo-00> [arquivo.docx]
context: fork
agent: class-descriptor
---

Gere o documento de aula (AULA.MD) do projeto indicado abaixo. A entrada é o caminho relativo, a partir da raiz do repositório, até a raiz do projeto, opcionalmente seguido do nome do `.docx` que está em `aula/`:

<entrada>$ARGUMENTS</entrada>

Se o valor entre as tags `<entrada>` estiver vazio, nenhum caminho foi informado. Nesse caso, ou se a entrada for inválida, siga as regras de validação das suas instruções, responda com a mensagem correspondente e não gere nada.
