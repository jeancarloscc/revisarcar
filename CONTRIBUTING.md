# Como contribuir

Obrigado pelo interesse em contribuir com o RevisarCar! Correções, melhorias e sugestões são bem-vindas.

## Antes de começar

- Para mudanças grandes (uma funcionalidade nova, por exemplo), abra uma issue antes para conversarmos sobre a ideia. Assim ninguém perde tempo com algo que não vai entrar.
- Para correções pequenas (bug, texto, erro de digitação), pode abrir o pull request direto.

## Passo a passo

1. Faça um fork do repositório e crie uma branch a partir da `main`.
2. Faça as mudanças.
3. Rode a análise e os testes:
   ```
   flutter analyze
   flutter test
   ```
   Todos os testes precisam passar. A análise já mostra alguns avisos antigos; o importante é não ter erros nem avisos novos.
4. Abra um pull request explicando o que mudou e por quê.

Todo pull request é revisado antes de entrar. Posso pedir ajustes ou, em alguns casos, não aceitar a mudança.

## Firebase e login

Os testes não precisam do Firebase e rodam com `flutter test`.

Para rodar o app com login, você vai precisar de um projeto Firebase próprio, porque o login com Google só funciona com as chaves cadastradas no projeto original. Configure com `flutterfire configure`, mas **não inclua no pull request** os arquivos `android/app/google-services.json`, `lib/firebase_options.dart` e `firebase.json` gerados para o seu projeto.

## Padrão de commits

As mensagens seguem o padrão [Conventional Commits](https://www.conventionalcommits.org/pt-br/), em português:

```
tipo(escopo): descrição curta no presente
```

Tipos mais usados: `feat` (funcionalidade nova), `fix` (correção), `refactor`, `test`, `docs`, `build` (dependências e compilação), `chore`.

Exemplos:

```
feat(checklist): adiciona aba de checklist do veículo
fix(auth): corrige o login com Google no build release
```

## Publicar uma versão

Passos para quem mantém o projeto. O build de release precisa do arquivo `android/key.properties`, que fica fora do git, com `storeFile`, `storePassword`, `keyAlias` e `keyPassword`.

1. Atualize `version` no `pubspec.yaml`, seguindo o [SemVer](https://semver.org/lang/pt-BR/). O número depois do `+` precisa aumentar a cada versão publicada, senão o Android não instala a atualização.
2. Faça o commit, envie para a `main` e gere o APK:
   ```
   flutter build apk --release
   ```
3. Instale `build/app/outputs/flutter-apk/app-release.apk` em um celular, por cima da versão anterior, e confira o app.
4. Copie o APK com o nome da versão e crie a tag (troque `X.Y.Z`):
   ```
   cp build/app/outputs/flutter-apk/app-release.apk revisarcar-X.Y.Z.apk
   git tag -a vX.Y.Z -m "RevisarCar X.Y.Z"
   git push origin vX.Y.Z
   ```
5. Crie a release **com o APK anexado**. Sem ele, ninguém consegue baixar a versão:
   ```
   gh release create vX.Y.Z revisarcar-X.Y.Z.apk --title "RevisarCar X.Y.Z" --notes-file notas.md
   ```
   Use o texto da release anterior como modelo para o `notas.md`. Depois, apague o APK copiado e o `notas.md`.

## Licença

Ao enviar uma contribuição, você concorda que ela será distribuída sob a mesma licença do projeto, a [GNU GPL v3.0](LICENSE).
