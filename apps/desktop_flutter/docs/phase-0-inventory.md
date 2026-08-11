# Fase 0 - Inventario offline

Este inventario substitui a premissa anterior de API. O produto desktop sera
offline e nao tera login, cadastro, pagamentos online, assinaturas online nem
area administrativa.

## Referencias do sistema atual

| Area atual | Uso na migracao offline |
| --- | --- |
| Login e cadastro | Fora do escopo desktop. |
| Dashboard | Referencia visual, se houver necessidade de tela inicial. |
| Nutricao | Dominio principal a portar para Dart local. |
| Pagamentos | Fora do escopo desktop. Controle comercial fica fora do app. |
| Admin | Fora do escopo desktop. |
| API NestJS | Fora do runtime desktop; serve apenas como referencia de regra atual. |

## Dominio principal

O modulo nutricional sera portado para execucao local:

- Entrada
- Precificacao
- Alimentos
- Formulacao
- Misturador
- Rentabilidade

## Status do motor Dart

O primeiro nucleo local ja cobre os calculos de `Entrada`, `PBmic`,
`Formulacao` e `Rentabilidade`, usando parametros de alimento e dieta em Dart
puro. As proximas etapas sao ampliar os cenarios dourados e conectar esse
motor nas telas Flutter.

## Licenciamento

O aplicativo deve liberar uso apenas quando houver uma licenca assinada para o
fingerprint da maquina atual. O mesmo arquivo de licenca copiado para outro
computador deve ser recusado.

Campos minimos da licenca:

- `customerId`
- `customerName`
- `machineFingerprint`
- `issuedAt`
- `expiresAt`, opcional
- `features`, opcional

## Criterios de paridade para Nutricao

Os cenarios dourados devem cobrir entrada, precificacao, alimentos,
formulacao, misturador e rentabilidade. Percentuais digitados como `32,5`
devem ser convertidos internamente para `0.325`; campos `g/kg`, `mg/kg` e
`UI/kg` nao seguem a regra percentual.
