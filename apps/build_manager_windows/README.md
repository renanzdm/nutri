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

Sem Inno Setup o gerenciador entrega um `.zip` com a pasta Release completa.

Consulte `../../docs/gerenciador-build-licencas-windows.md` para o fluxo de
build e ativacao.
