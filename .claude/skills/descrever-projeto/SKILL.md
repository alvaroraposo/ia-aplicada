---
name: descrever-projeto
description: Analisa um projeto de exemplo do curso e grava a descrição completa (funcionalidade, arquitetura, pacotes, scripts, pastas e funções) em EXEMPLO.MD na raiz do projeto. Use quando o usuário pedir para descrever, analisar ou documentar um exemplo.
argument-hint: <caminho relativo do projeto, ex.: modulo01/exemplo01-ecommerce-recomendations>
context: fork
agent: project-descriptor
---

Analise o projeto cujo caminho relativo, a partir da raiz do repositório, é:

<caminho>$ARGUMENTS</caminho>

Se o valor entre as tags `<caminho>` estiver vazio, nenhum caminho foi informado. Nesse caso, ou se o caminho for inválido, siga as regras de validação das suas instruções, responda com a mensagem correspondente e não analise nada.
