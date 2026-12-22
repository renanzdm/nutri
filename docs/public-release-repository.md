# Atualizações com código-fonte privado

Este projeto publica os instaladores em um repositório público separado. O código-fonte pode permanecer privado, enquanto o aplicativo acessa publicamente o manifesto de atualização e os arquivos da Release.

## Configuração única

1. Crie um novo repositório público no GitHub, por exemplo `nutri-releases`.
2. No repositório privado do código, abra **Settings > Secrets and variables > Actions**.
3. Crie o secret `RELEASE_REPOSITORY` com o valor `renanzdm/nutri-releases`.
4. Crie um fine-grained Personal Access Token no GitHub com acesso somente ao repositório público de Releases e permissão **Contents: Read and write**.
5. Salve esse token como o secret `RELEASE_TOKEN` no repositório privado. Nunca coloque o token no código.
6. Crie uma tag de versão no formato `v1.0.0` e envie-a para o repositório privado:

   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```

O workflow `Build Linux release` compila o pacote, cria a Release no repositório público, publica os instaladores e atualiza o `latest.json`.

Durante a migração, o mesmo `latest.json` também é publicado na Release do repositório antigo. Isso permite que versões antigas encontrem uma atualização; depois que os usuários migrarem, o repositório antigo poderá ser tornado privado.

## URL usada pelo aplicativo

Depois da configuração, a URL será:

```text
https://github.com/renanzdm/nutri-releases/releases/latest/download/latest.json
```

O nome `renanzdm/nutri-releases` deve ser substituído pelo valor usado no secret `RELEASE_REPOSITORY`.

## Teste

Após a primeira publicação, abra a URL do manifesto no navegador. Ela deve retornar um JSON contendo a versão e a seção `linux`. Só depois distribua uma nova versão do aplicativo configurada com essa URL.
