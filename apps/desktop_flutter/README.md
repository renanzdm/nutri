# Nutribovinos Desktop

Aplicacao Flutter para a versao desktop offline do Nutribovinos. Esta pasta e
independente dos aplicativos JavaScript existentes; nenhum arquivo em
`apps/web` ou `apps/api` faz parte desta migracao.

## Estado atual

O projeto contem o scaffold Flutter para Windows, o plano offline, a fundacao
inicial, o app shell, configuracao local, formatadores brasileiros e o nucleo
de licenciamento por maquina.

O modulo nutricional ja opera localmente com abas de entrada, precificacao,
alimentos, formulacao, misturador e rentabilidade. Os dados podem ser salvos e
carregados em JSON local.

## Arquitetura alvo

```text
Flutter Desktop offline
  -> licenca local assinada
  -> motor nutricional em Dart
  -> arquivos/preferencias locais
```

Nao ha API, login ou cadastro no produto desktop.

## Como executar o scaffold

```powershell
cd apps\desktop_flutter
flutter run -d windows
```

Para configurar ambiente e chave publica de licenca no build:

```powershell
flutter run -d windows --dart-define=APP_ENV=development --dart-define=LICENSE_PUBLIC_KEY=<chave-publica-base64>
```

## Validacoes

```powershell
flutter analyze
flutter test
```

## Atualizacoes pelo GitHub Releases

O aplicativo possui a acao `Verificar atualizacoes` no menu lateral. Para
ativa-la em uma versao distribuida, gere um manifesto baseado em
`docs/latest.json.example`, publique os arquivos em uma GitHub Release e
informe a URL HTTPS do manifesto no build:

```powershell
flutter run -d windows `
  --dart-define=APP_VERSION=1.0.1 `
  --dart-define=UPDATE_MANIFEST_URL=https://raw.githubusercontent.com/USUARIO/REPOSITORIO/main/apps/desktop_flutter/docs/latest.json
```

O SHA-256 precisa ser calculado sobre o arquivo final publicado. No Windows,
use `Get-FileHash`; no Linux, use `sha256sum`. O aplicativo nao baixa arquivos
que nao estejam em HTTPS ou cujo hash nao corresponda ao manifesto.

Em producao, o aplicativo verifica automaticamente uma nova versao 30 segundos
apos iniciar e depois a cada seis horas. O pacote e salvo em `Downloads`; no
Windows, o instalador e aberto automaticamente e o aplicativo atual fecha para
permitir a instalacao.

## Dados locais

No Linux, o pacote distribuido e um AppImage. O workflow
`.github/workflows/build-linux-release.yml` gera esse pacote quando uma tag
`vX.Y.Z` e publicada no GitHub e atualiza o `latest.json` da release.

O perfil nutricional salvo pela interface fica em:

```text
%APPDATA%\Nutribovinos\nutrition-profile.json
```

## Limites desta pasta

- A interface sera feita em Flutter/Dart para desktop Windows inicialmente.
- O aplicativo final sera offline e nao fara chamadas para API.
- Nao havera login, cadastro, painel admin, assinaturas online ou pagamentos
  online no desktop.
- A planilha nutricional continuara como referencia historica e nao sera
  distribuida nem exposta na interface.
