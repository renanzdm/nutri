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
https://github.com/renanzdm/nutri-releases/releases/latest/download/latest.json
```

O código-fonte é baixado de `renanzdm/nutri`, enquanto os instaladores são
publicados em `renanzdm/nutri-releases`. Essas URLs ficam configuradas em
`BuildManagerPage`. Se o repositório for transferido, altere as duas constantes.

Durante a migração, o gerenciador publica apenas o `latest.json` no repositório
antigo. Assim, versões antigas encontram a atualização e passam a usar o novo
repositório público.

## Publicar o pacote Linux

O pacote Linux e gerado pelo GitHub Actions, porque o build manager roda no
Windows. Depois que o gerenciador publicar uma release com a tag `vX.Y.Z`, o
workflow `.github/workflows/build-linux-release.yml` compila o Flutter para
Linux, cria um AppImage e um `.deb` e adiciona os dois arquivos na mesma
release. O `latest.json` usa o `.deb` para a atualizacao Linux e registra o
formato e o SHA-256 do pacote.

O workflow tambem e acionado automaticamente quando uma release e publicada.
Para corrigir uma release antiga, abra a aba `Actions`, selecione `Build Linux
release`, clique em `Run workflow` e informe a tag existente.
