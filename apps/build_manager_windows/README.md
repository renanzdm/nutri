# Gerenciador de Builds Nutribovinos

Aplicativo interno para baixar o projeto Nutribovinos de um repositorio GitHub,
gerar a versao Windows com licenciamento habilitado e emitir licencas por
computador.

## Executar em desenvolvimento

```powershell
flutter pub get
flutter run -d windows
```

## Dependencias da maquina de build

- Git com acesso ao repositorio informado;
- Flutter;
- Visual Studio com Desktop development with C++;
- Inno Setup 6, opcional, para produzir instalador `.exe`.
- GitHub CLI (`gh`), autenticado com `gh auth login`, para publicar Releases.

Sem Inno Setup o gerenciador entrega um `.zip` com a pasta Release completa.

Consulte `../../docs/gerenciador-build-licencas-windows.md` para o fluxo de
build e ativacao.

## Publicar uma versao no GitHub

Na primeira vez, instale o GitHub CLI e autentique a maquina:

```powershell
gh auth login
gh auth status
```

Na aba `Build Windows`, informe a versao e, opcionalmente, as notas da
release. Use `Gerar e publicar no GitHub`. O gerenciador ira gerar o
instalador, calcular o SHA-256, criar a tag `vX.Y.Z` e publicar o instalador e
o manifesto `latest.json` na Release.

O aplicativo publicado consulta automaticamente:

```text
https://github.com/renanzdm/nutri/releases/latest/download/latest.json
```

O nome do repositorio esta configurado atualmente como `renanzdm/nutri` em
`BuildManagerPage`. Altere essa constante se o repositorio for transferido.
