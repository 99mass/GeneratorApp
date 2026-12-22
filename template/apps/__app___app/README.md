# __app___app

L'application __DISPLAY_NAME__ (composition root : configuration, injection,
navigation). Installation, `.env` et lancement : [README du dépôt](../../README.md).

| | |
|---|---|
| Identifiant (iOS et Android) | `__BUNDLE_ID__` |
| Version | `version:` de `pubspec.yaml` |

## Version de l'app

La version vient de `pubspec.yaml` (`version: 0.1.0+1`). L'app l'annonce à
l'API dans le `User-Agent` (`__App__/0.1.0 (android 14)`).

- Sans option, l'app prend `versionPubspec`
  (`lib/src/config/version_app.dart`). Un test la compare au pubspec :
  changer la `version` du pubspec demande de la reporter là.
- Un build peut la passer lui-même (`__APP___VERSION`), par exemple quand
  il change la version native avec `--build-name` :

```bash
VERSION=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
flutter build apk --dart-define=__APP___VERSION="$VERSION"
```

## Publier sur le Play Store (Android)

En CI : workflow `android-play` de Codemagic, voir
[docs/publication-android.md](../../docs/publication-android.md). À la main :

La version release est signée avec la **clé d'upload** décrite dans
`android/key.properties`. Ce fichier et le keystore restent **hors du
dépôt** (`android/.gitignore` ignore `key.properties`, `*.jks` et
`*.keystore`). Google signe ensuite l'app avec sa propre clé (Play App
Signing).

| Situation | Résultat |
|---|---|
| `android/key.properties` présent | La release est signée avec la clé d'upload. Une clé manquante ou vide dans le fichier arrête la construction. |
| `android/key.properties` absent | La release est signée avec la clé debug, pour les essais locaux. Gradle écrit un `AVERTISSEMENT` dans le journal. Le Play Store refuse ce binaire. |
| `-P __appCamel__StoreRelease=true` sans `android/key.properties` | La construction échoue avec un message explicite. À mettre sur toute construction destinée au store. |

### 1. Créer la clé d'upload (une seule fois)

```bash
keytool -genkeypair -v \
  -keystore ~/__appKebab__-upload.jks -storetype PKCS12 \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -alias upload
```

Rangez le keystore **et** son mot de passe dans le coffre de l'équipe
(gestionnaire de mots de passe). Ne les envoyez jamais par messagerie ni
par e-mail.

### 2. Remplir `key.properties`

```bash
cd apps/__app___app/android
cp key.properties.example key.properties
```

Puis remplacez les valeurs : `storeFile` (chemin absolu, ou relatif au
dossier `android/`), `storePassword`, `keyAlias` (`upload`) et
`keyPassword` (avec un keystore PKCS12, le même que `storePassword`).

### 3. Construire l'AAB

Avant : le `.env` embarqué doit viser la production (`APP_ENV=prod`), et le
numéro de build (`+N`) doit dépasser celui du dernier envoi.

```bash
cd apps/__app___app
VERSION=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
flutter build appbundle --release -P __appCamel__StoreRelease=true \
  --obfuscate --split-debug-info=build/symbols/$VERSION \
  --dart-define=__APP___VERSION="$VERSION"
```

Vérifiez que l'AAB porte le certificat d'upload, et pas `CN=Android Debug` :

```bash
keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab
```

## Publier sur l'App Store (iOS)

En CI : workflow `ios-testflight` de Codemagic, voir
[docs/publication-ios.md](../../docs/publication-ios.md). À la main (Xcode,
signature configurée dans Xcode) :

```bash
cd apps/__app___app
VERSION=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
flutter build ipa --release \
  --obfuscate --split-debug-info=build/symbols/$VERSION \
  --dart-define=__APP___VERSION="$VERSION"
```

## Garder les symboles

`--obfuscate` rend le code Dart illisible dans le binaire ;
`--split-debug-info` écrit à part, dans `build/symbols/<version>`, les
symboles qui permettent de relire une trace d'erreur. Archivez-les hors du
dépôt, avec le binaire envoyé, **pour chaque version publiée** :

```bash
flutter symbolize -i trace.txt \
  -d build/symbols/<version>/app.android-arm64.symbols
```

## Construire en CI

La CI (`.github/workflows/ci.yml`) construit l'app à chaque push, sans
signature ni publication : `build-android` (`flutter build apk --debug`) et
`build-ios` (`flutter build ios --no-codesign`). Les clés restent hors de la
CI GitHub.
