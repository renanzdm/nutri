# AGENTS.MD

## Projeto

Nutribovinos e um monorepo para um sistema web com backend proprio.

- `apps/web`: frontend em Next.js.
- `apps/api`: backend em NestJS.
- `docs`: documentacao do projeto.
- `MENTORIA_decrypted.xlsx`: planilha base usada internamente como motor de calculo nutricional.

O objetivo do modulo nutricional e transformar a planilha em uma experiencia de software. A interface pode usar tabelas quando fizer sentido operacional, mas nao deve expor coordenadas, linhas, colunas ou nomes internos de celulas para o usuario final.

## Ambiente

Use o `package.json` da raiz como fonte principal.

- Node declarado: `>=24 <25`.
- Frontend roda na porta `3001`.
- API Nest roda na porta padrao do projeto, normalmente `3000`.

Comandos principais:

```bash
npm run dev:web
npm run dev:api
npm run build:web
npm run build:api
npm run lint:web
npm run lint:api
npm run test:api
```

Validacoes TypeScript usadas com frequencia durante o desenvolvimento:

```bash
cmd /c npx tsc -p apps/web/tsconfig.json --noEmit
```

```bash
cmd /c npx tsc apps/api/src/modules/nutrition/nutrition.service.ts apps/api/src/modules/nutrition/dto/calculate-nutrition.dto.ts --noEmit --target es2022 --module nodenext --moduleResolution nodenext --esModuleInterop --experimentalDecorators --emitDecoratorMetadata --skipLibCheck --strictNullChecks --noImplicitAny
```

## Estrutura Importante

Frontend do modulo nutricional:

- `apps/web/src/features/nutrition/components/nutrition-page.tsx`
- `apps/web/src/features/nutrition/types/nutrition.ts`
- `apps/web/src/features/nutrition/services/nutrition-client.ts`

Backend do modulo nutricional:

- `apps/api/src/modules/nutrition/nutrition.service.ts`
- `apps/api/src/modules/nutrition/dto/calculate-nutrition.dto.ts`
- `apps/api/src/modules/nutrition/nutrition.types.ts`

Documentacao relevante:

- `docs/planilha-nutricao.md`
- `docs/backend-detalhado.md`
- `docs/relacionamento-tabelas.md`

## Modulo Nutricional

O backend ainda usa a planilha como referencia interna para preservar os calculos. O frontend envia parametros de negocio; o backend traduz esses parametros para o motor de calculo.

Abas atuais do modulo:

- `Entrada`: dados do animal, sistema, pesos, ganho e ajuste de consumo.
- `Precificacao`: catalogo de alimentos com custo por kg e materia seca.
- `Alimentos`: composicao nutricional dos alimentos em formato de tabela.
- `Formulacao`: participacao dos alimentos na dieta e resultados nutricionais.
- `Misturador`: capacidades e configuracoes operacionais.
- `Rentabilidade`: premissas economicas e resultados financeiros.

### Regras de UX

- Preferir nomes de negocio: alimento, dieta, materia seca, custo, proteina, minerais, rentabilidade.
- Nao mostrar referencias internas da planilha para o usuario final.
- Percentuais devem ser amigaveis: o usuario digita `32,5`, o sistema converte internamente para `0.325`.
- Campos em `g/kg`, `mg/kg` e `UI/kg` nao devem ser convertidos como porcentagem.
- Em tabelas grandes, usar cabecalho fixo e primeira coluna fixa quando possivel.

### Precificacao

A aba Precificacao edita:

- custo por kg de materia original
- materia seca

Ela calcula ou exibe:

- custo por tonelada de materia original
- custo por tonelada de materia seca

### Alimentos

A aba Alimentos edita composicao nutricional. Nome e materia seca vem da Precificacao.

Campos cobertos:

- NDT, proteina bruta, PDR, FDN, FDNfe, extrato etereo
- Ca, P, K, S, Na, Mg
- Co, Cu, I, Mn, Se, Zn, Cr
- Monensina, Virginiamicina, Salinomicina
- Amido, Vitamina A

### Formulacao

A aba Formulacao edita a participacao de cada alimento na dieta em materia seca.

Ela deve mostrar:

- total da dieta
- diferenca para 100%
- consumo em kg MS/dia e kg MO/dia
- percentual da dieta em materia original
- custo por dia
- custo por kg de materia seca
- painel de resultados nutricionais com nivel da dieta, final e adaptacao

## Cuidados Tecnicos

- Ao alterar campos do frontend que alimentam calculo, confira se existe mapeamento correspondente em `nutrition.service.ts`.
- O mapeamento interno pode conhecer nomes de abas e celulas, mas isso nao deve aparecer na interface.
- Ao adicionar novo parametro de negocio, preferir chaves claras em ingles/camelCase dentro de `parameters`.
- A planilha pode ter nomes com acentos; no terminal do Windows pode aparecer mojibake. Se houver duvida, valide com build/tsc em vez de confiar apenas na renderizacao do terminal.
- Nao remover a planilha base nem o arquivo descriptografado sem confirmar com o usuario.
- Evite alterar arquivos fora do escopo. O workspace pode estar com mudancas locais do usuario.

## Banco, Auth e Assinaturas

O sistema tambem possui fluxo de autenticacao, painel admin, assinaturas e pagamentos Pix manuais.

Antes de mexer nesses fluxos:

- Verifique os models Prisma.
- Verifique as rotas/modulos de auth, users, subscriptions e payments.
- Mantenha o admin baseado no papel do usuario.
- Pagamento Pix atual e manual, sem gateway externo.

## Estilo de Trabalho

- Use `rg` para buscas quando possivel.
- Use `apply_patch` para edicoes manuais.
- Rode validacoes focadas apos alterar front ou API.
- Se `npm run build:api` falhar por permissao ao limpar `dist`, use validacao TypeScript focada ou solicite aprovacao somente se for realmente necessario.
- Seja cuidadoso com comandos destrutivos; nao use `git reset --hard` nem descarte mudancas do usuario.
