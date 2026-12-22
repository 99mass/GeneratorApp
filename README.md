# GenatorApp : créer une app Flutter en une commande

Crée un monorepo Flutter complet, sur le modèle de BleomMobile, à partir du
seul nom de l'app :

```bash
./create_app.sh "Bleom Pay"
```

En une trentaine de secondes, `./BleomPayMobile/` contient :

- **Clean Architecture en packages** : `bleom_pay_core` (Result, Failure,
  UseCase), `bleom_pay_network` (Dio → Result), `bleom_pay_design_system`
  (tokens, thème, composants), et une feature complète, `auth`
  (domain / data / presentation), connexion, session et déconnexion, à copier
  pour chaque nouvelle feature ;
- **l'app** `apps/bleom_pay_app` : `.env`, injection `get_it`, Riverpod,
  `go_router` avec redirection selon la session, journal des erreurs,
  version dans le `User-Agent` ; dossiers `android/` et `ios/` générés par
  `flutter create`, avec le même identifiant (`com.agiltym.bleompay`), le nom
  affiché, la permission réseau, `PrivacyInfo.xcprivacy` et la signature
  release Android (`key.properties`) ;
- **les règles** : `bleom_pay_lints` (very_good_analysis + règles maison),
  `bleom_pay_tooling` (vérification d'architecture entre couches, seuil de
  couverture 80 %), hooks git (format, analyse, architecture, Conventional
  Commits) ;
- **Melos + pub workspaces** : `melos run ci`, `ci:touches`, `test`,
  `coverage:check`… ;
- **la CI GitHub** (qualité, tests des packages touchés, builds Android et
  iOS, titre de PR, PR vers `main` depuis `develop`), Dependabot, template de
  PR, CODEOWNERS ;
- **Codemagic** : TestFlight (iOS) et piste interne du Play Store (Android) ;
- **la doc** : README, CONTRIBUTING, ARCHITECTURE, ADR, guides de publication ;
- **git** : commit initial sur `main`, branche `develop` active, hooks
  branchés.

Le projet généré passe `melos run ci` (format, analyse stricte, architecture,
tests, couverture) dès sa création.

## Prérequis

| Outil | Pourquoi |
|---|---|
| Flutter 3.47 (Dart 3.13) ou plus, idéalement via FVM | `flutter create`, `pub get`, analyse |
| Python 3 | Rendu du modèle (présent sur macOS avec les outils Xcode) |
| Git | Dépôt initial (sinon `--no-git`) |
| Melos (`dart pub global activate melos 8.9.0`) | Seulement pour `--ci`, et ensuite pour travailler |

Si FVM a la version demandée (`--flutter`, 3.47.2 par défaut), le script
l'utilise et lie `.fvm/` dans le projet.

## Utilisation

```bash
./create_app.sh "Nom de l'app" [options]
```

| Option | Défaut | Rôle |
|---|---|---|
| `--prefix <prefixe>` | déduit du nom (`bleom_pay`) | Préfixe des packages, en snake_case, 24 caractères au plus |
| `--org <org>` | `com.agiltym` | Organisation de l'identifiant |
| `--bundle-id <id>` | `<org>.<prefixe sans _>` | Identifiant iOS et Android |
| `--output <dossier>` | `./<NomPascal>Mobile` | Dossier créé (doit être absent ou vide) |
| `--github <owner/repo>` | — | URL du dépôt (Melos) et commande de création affichée à la fin |
| `--api-prod`, `--api-staging`, `--api-dev` | `https://api*.example.com` | URL de l'API par environnement |
| `--flutter <version>` | `3.47.2` | Version de Flutter épinglée (`.fvmrc`, CI, Codemagic) |
| `--melos <version>` | `8.9.0` | Version de Melos |
| `--no-git` | — | Pas de dépôt git |
| `--skip-checks` | — | Pas d'analyse ni de vérification d'architecture à la fin |
| `--ci` | — | Lance tout `melos run ci` à la fin (tests et couverture, ~2 min) |

Exemple complet :

```bash
./create_app.sh "Bleom Pay" \
  --github APP-INSURANCE/BleomPayMobile \
  --api-prod https://api.bleompay.io \
  --api-staging https://api-test.bleompay.io \
  --api-dev https://api-dev.bleompay.io \
  --ci
```

Le nom ne peut contenir que des lettres (accents compris), des chiffres, des
espaces, des tirets et des points, 30 caractères au plus : il entre tel quel
dans le code Dart, le YAML et les fichiers natifs.

### L'avoir partout

```bash
ln -s "$PWD/create_app.sh" /usr/local/bin/create-flutter-app
create-flutter-app "Bleom Pay"
```

## Après la création

Le résumé affiché à la fin liste ce qui reste à faire :

1. les URL d'API, si vous avez gardé les exemples `example.com` ;
2. `.github/CODEOWNERS` ;
3. créer le dépôt GitHub (`gh repo create … --private --source .`), pousser
   `main` et `develop`, puis poser les règles des branches
   (`docs/ARCHITECTURE.md` §8) ;
4. Codemagic : `docs/publication-ios.md` et `docs/publication-android.md`.

## Faire évoluer le modèle

Tout le projet généré vient de [`template/`](template/). Les noms y sont des
jetons, remplacés dans les contenus **et** les chemins :

| Jeton | Exemple |
|---|---|
| `__app__` | `bleom_pay` (préfixe ; `__app___core` → `bleom_pay_core`) |
| `__App__` | `BleomPay` (classes) |
| `__appCamel__` | `bleomPay` |
| `__APP__` | `BLEOM_PAY` |
| `__appKebab__` | `bleom-pay` |
| `__DISPLAY_NAME__` | `Bleom Pay` |
| `__ORG__`, `__BUNDLE_ID__` | `com.agiltym`, `com.agiltym.bleompay` |
| `__FLUTTER_VERSION__`, `__MELOS_VERSION__` | `3.47.2`, `8.9.0` |
| `__REPO_URL__` | `https://github.com/…` |
| `__API_PROD__`, `__API_STAGING__`, `__API_DEV__` | URL des API |
| `__DATE__` | date de création (ADR) |

Le rendu échoue si un jeton reste dans un fichier généré. Dans `template/`,
les fichiers Dart ne compilent pas tels quels : l'analyseur de VS Code ignore
ce dossier (`.vscode/settings.json`). Pour vérifier une modification du
modèle, générez un projet et lancez `melos run ci` :

```bash
./create_app.sh "Essai" --output /tmp/EssaiMobile --no-git --ci
```

Le préfixe change la longueur des lignes : dans les commentaires et les
chaînes du modèle, gardez de la marge (un préfixe peut faire 24 caractères).
`dart format` reformate le code, pas les commentaires.

| Fichier | Rôle |
|---|---|
| `create_app.sh` | Le script : vérifications, `flutter create`, rendu, `pub get`, `dart fix`, format, contrôles, git |
| `scripts/genator.py` | Noms dérivés, rendu du modèle, tri des dépendances, ajustements Android et iOS |
| `template/` | Le monorepo modèle |
