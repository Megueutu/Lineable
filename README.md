# Lineable

App mobile (Flutter) de notas conectadas: Espaços, grafos de conhecimento, timelines e anotações soltas na mesma interface. Os dados são arquivos Markdown com frontmatter, compatíveis com Obsidian.

- Especificação: [docs/spec.md](docs/spec.md)
- Design: [DESIGN.md](DESIGN.md)
- Tecnologia e performance: [docs/tech.md](docs/tech.md)
- Roadmap: [docs/roadmap.md](docs/roadmap.md)

## Rodando

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # freezed + drift
flutter run
```

Na primeira abertura, "Ver exemplo" na inicial cria um vault de demonstração (Espaços, sub-espaço, Lines manual e automática).

- Vault: `<documentos do app>/Lineable` (arquivos `.md`, fonte da verdade).
- Índice SQLite e prévias: diretório de suporte do app (descartáveis; "Reconstruir índice" em Ajustes).
- Catálogo de componentes (debug): rota `/dev/catalog`.

## Testes

```sh
flutter test                      # unidade, widget e benchmarks
dart run tool/gen_vault.dart      # vault sintético para medir performance
flutter test tool/render_icon_test.dart   # regera o ícone do app
```

## Release (Android)

Crie `android/key.properties` (nunca versionado):

```properties
storeFile=/caminho/para/lineable.jks
storePassword=...
keyAlias=lineable
keyPassword=...
```

```sh
flutter build apk --release --split-per-abi
```

Sem `key.properties`, o build de release usa a chave de debug (instala, mas não serve para loja).
