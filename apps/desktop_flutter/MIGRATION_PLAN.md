# Plano de migracao para Flutter Desktop offline

## Objetivo e fronteiras

Migrar a experiencia do Nutribovinos para um aplicativo Flutter Desktop
offline, inicialmente para Windows. O software nao tera login, cadastro,
painel admin, assinaturas online, pagamentos online nem chamadas para API.

Depois do build, o instalador sera distribuido aos clientes. O controle de uso
sera feito por licenca offline vinculada a um unico computador.

O codigo atual em Next.js e NestJS sera preservado sem alteracoes. Ele continua
servindo apenas como referencia de interface e regra de negocio durante a
migracao.

## Arquitetura alvo

```text
Aplicacao Windows (Flutter/Dart)
  |- apresentacao: telas, navegacao, design system e acessibilidade
  |- aplicacao: estado local, validacao e casos de uso
  |- dominio: regras nutricionais/economicas puras
  |- licenciamento: fingerprint da maquina e licenca assinada
  `- infraestrutura: arquivos locais, preferencias e logs
```

Nao existe API no produto final. Todo calculo e toda regra necessaria para uso
do cliente devem rodar dentro do aplicativo.

## Licenciamento offline por computador

Fluxo recomendado:

1. O aplicativo mostra o fingerprint da maquina do cliente.
2. Esse fingerprint e enviado para a equipe Nutribovinos por atendimento,
   email ou outro processo comercial.
3. A equipe gera uma licenca assinada contendo `customerId`, nome do cliente,
   fingerprint da maquina, data de emissao, validade opcional e modulos
   liberados.
4. O cliente importa o arquivo de licenca no aplicativo.
5. O aplicativo valida a assinatura usando uma chave publica embutida no build.
6. Se o fingerprint da licenca for diferente do computador atual, o app nao
   libera o uso.

Observacao importante: sem internet, nao ha como bloquear em tempo real uma
licenca copiada depois da emissao. A protecao correta para esse requisito e
emitir a licenca para uma maquina especifica e validar assinatura localmente.

## Fase 0 - Escopo offline e inventario (concluida)

1. Remover do alvo desktop os fluxos de login, cadastro, API, admin,
   assinaturas online e pagamentos online.
2. Registrar quais partes do web atual servem apenas como referencia visual e
   quais regras devem virar Dart local.
3. Definir que o modulo nutricional sera o primeiro dominio de negocio portado.

## Fase 1 - Fundacao Flutter Desktop (concluida)

1. Estrutura `lib/` por camadas: `core`, `features`, `shared` e `app`.
2. App shell com navegacao desktop.
3. Tema base e componentes operacionais.
4. Configuracao local por `--dart-define`.
5. Formatadores brasileiros e testes unitarios.

## Fase 2 - Licenciamento offline (em andamento)

1. Gerar fingerprint local da maquina.
2. Validar licenca assinada com Ed25519 usando chave publica no app.
3. Criar tela para exibir fingerprint e importar arquivo de licenca.
4. Guardar a licenca em pasta local da aplicacao.
5. Bloquear o modulo nutricional quando a licenca estiver ausente, invalida,
   expirada ou emitida para outro computador.

## Fase 3 - Motor nutricional local em Dart (em andamento)

1. Criar cenarios dourados com base nos resultados atuais.
2. Portar entradas, precificacao, alimentos, formulacao, misturador e
   rentabilidade para Dart puro.
3. Remover dependencia operacional da planilha no runtime do aplicativo.
4. Validar tolerancias numericas por indicador.

Status atual: o primeiro motor Dart local foi criado com `Entrada`, `PBmic`,
`Formulacao` e `Rentabilidade`, ainda sem UI final e sem persistencia local.

## Fase 4 - UI nutricional offline

1. Construir as telas do modulo nutricional em Flutter.
2. Preservar UX de negocio: percentuais digitados como `32,5`, unidades
   corretas para `g/kg`, `mg/kg` e `UI/kg`, tabelas com cabecalho fixo quando
   necessario.
3. Nao expor celulas, coordenadas ou nomes internos de planilha.
4. Salvar dados locais do cliente quando fizer sentido operacional.

Status atual: as abas `Entrada`, `Precificacao`, `Alimentos`, `Formulacao`,
`Misturador` e `Rentabilidade` ja existem em Flutter. O catalogo editavel foi
separado em arquivo proprio e a persistencia local JSON foi iniciada.

## Fase 5 - Instalador e distribuicao

1. Gerar build Windows.
2. Criar instalador.
3. Definir local padrao para arquivo de licenca.
4. Testar instalacao em maquina limpa.
5. Testar copia da mesma licenca para outra maquina e confirmar bloqueio.

## Proxima entrega recomendada

Build, instalador e licenca ficaram fora desta etapa por decisao de produto.
Quando essa frente for retomada, concluir a importacao de licenca, assinar o
build Windows e validar instalacao em maquina limpa.
