# __DISPLAY_NAME__ Mobile

Monorepo Flutter de __DISPLAY_NAME__ : **Clean Architecture découpée en
packages**, géré avec [Melos](https://melos.invertase.dev) et les pub workspaces.

L'objectif : séparer strictement les couches et rendre la logique
**réutilisable**. Le monorepo contient une application, **__DISPLAY_NAME__**
(`apps/__app___app`), et une feature d'exemple complète, **auth** (connexion,
session, déconnexion), à copier pour chaque nouvelle feature.

- Architecture détaillée et décisions : [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- Règles de contribution et revue de code : [CONTRIBUTING.md](CONTRIBUTING.md)
- Signature release et publication : [apps/__app___app/README.md](apps/__app___app/README.md),
  [docs/publication-ios.md](docs/publication-ios.md),
  [docs/publication-android.md](docs/publication-android.md)

---

## 1. Prérequis

| Outil | Version | Installation |
|---|---|---|
| Flutter | __FLUTTER_VERSION__ (épinglé dans `.fvmrc`) | via FVM, voir ci-dessous |
| FVM | dernière | `dart pub global activate fvm` |
| Melos | __MELOS_VERSION__ | `dart pub global activate melos __MELOS_VERSION__` |
| Git | ≥ 2.30 | — |
| Xcode (iOS, macOS seulement) | dernière version stable | App Store |

## 2. Installation (une seule fois)

```bash
# 1. Flutter à la version du projet
dart pub global activate fvm
fvm install                     # installe la version de .fvmrc
fvm use                         # lie .fvm/flutter_sdk (utilisé par VS Code)

# À faire une seule fois : FVM doit passer avant tout autre Flutter du PATH
# (Melos utilise le `dart` et le `flutter` du PATH, pas celui de .fvmrc).
fvm global __FLUTTER_VERSION__
echo 'export PATH="$HOME/fvm/default/bin:$PATH"' >> ~/.zshrc
exec zsh

# 2. Melos + dépendances de tous les packages
dart pub global activate melos __MELOS_VERSION__
melos bootstrap

# 3. Hooks git (format, lint, architecture, message de commit) et .env de l'app
melos run setup

# 4. Vérifier que tout est vert
melos run ci
```

## 3. Lancer l'application

La configuration (environnement, URL de l'API) est lue dans
`apps/__app___app/.env`, une copie de
[`.env.example`](apps/__app___app/.env.example) créée par `melos run setup`.
Ce fichier est embarqué dans l'app : **aucun secret** n'y entre.

```bash
cd apps/__app___app
flutter run
```

| Variable | Valeurs | Rôle |
|---|---|---|
| `APP_ENV` | `dev`, `staging`, `prod` | Environnement visé |
| `API_BASE_URL` | URL absolue, `https` (`http` accepté en `dev`) | Racine de l'API |

| Environnement | `APP_ENV` | `API_BASE_URL` |
|---|---|---|
| Production | `prod` | `__API_PROD__` |
| Recette | `staging` | `__API_STAGING__` |
| Développement | `dev` | `__API_DEV__` |

Un `.env` absent ou incomplet arrête l'app au démarrage avec un message qui
dit quoi faire.

Pour les builds de store, Codemagic écrit ce `.env` pour l'API choisie au
lancement du build : voir [docs/publication-ios.md](docs/publication-ios.md).

## 4. Commandes

Toutes les commandes se lancent **depuis la racine** du repo.

| Commande | Rôle |
|---|---|
| `melos bootstrap` | Installe les dépendances de tout le workspace |
| `melos run setup` | Active les hooks git du projet, crée le `.env` de l'app |
| `melos run format` | Formate tout le code Dart |
| `melos run format:check` | Échoue si un fichier n'est pas formaté |
| `melos run analyze` | Analyse statique (infos et warnings bloquants) |
| `melos run fix` | Applique les corrections automatiques du linter |
| `melos run check:architecture` | Vérifie les règles de dépendance entre couches |
| `melos run test` | Lance tous les tests avec couverture |
| `melos run test:dart` | Tests des packages Dart purs uniquement |
| `melos run test:flutter` | Tests des packages Flutter uniquement |
| `melos run coverage:check` | Vérifie la couverture ≥ 80 % par package |
| `melos run ci` | **Tout le pipeline, comme la CI sur `develop`** : tous les tests |
| `melos run ci:touches` | **Le pipeline d'une branche** (avant de pousser) : qualité complète, tests des packages touchés depuis `develop` et de leurs dépendants |
| `melos exec --scope=__app___auth_domain -- dart test` | Tests d'un seul package |
| `melos list` | Liste les packages du workspace |
| `melos clean` | Nettoie les fichiers générés |

## 5. Architecture

### Arborescence

```
.
├── apps/
│   └── __app___app/                   # Application __DISPLAY_NAME__ : composition root
├── packages/
│   ├── __app___lints/                 # Règles de lint partagées
│   ├── core/
│   │   ├── __app___core/              # Result, Failure, UseCase (pur Dart)
│   │   ├── __app___network/           # Client HTTP (Dio) -> Result
│   │   └── __app___design_system/     # Thème, tokens, composants UI
│   └── features/
│       └── auth/                      # Une feature = 3 packages
│           ├── __app___auth_domain/        # Entités, contrats, cas d'usage
│           ├── __app___auth_data/          # DTO, appels API, repository
│           └── __app___auth_presentation/  # Riverpod + écrans
├── tools/
│   ├── ci/                            # Tests des packages touchés (CI d'une branche)
│   └── __app___tooling/               # Check d'architecture, seuil de couverture
├── .githooks/                         # Hooks git (pre-commit, commit-msg)
├── .github/                           # CI, template de PR, CODEOWNERS, Dependabot
├── docs/                              # Architecture, ADR, publication
├── codemagic.yaml                     # Builds signés : TestFlight, Play Store
└── pubspec.yaml                       # Workspace + scripts Melos
```

### Les couches

```mermaid
graph TD
  APP[apps/*] --> PRES[presentation]
  APP --> DATA[data]
  APP --> DOM[domain]
  PRES --> DOM
  PRES --> DS[__app___design_system]
  DATA --> DOM
  DATA --> NET[__app___network]
  DOM --> CORE[__app___core]
  NET --> CORE
```

| Couche | Contient | Peut dépendre de | Ne doit **jamais** dépendre de |
|---|---|---|---|
| **domain** | Entités, contrats de repository, cas d'usage (règles métier) | `__app___core`, autres domain | Flutter, Dio, data, presentation |
| **data** | DTO JSON, appels API, implémentation des repositories | son domain, `__app___core`, `__app___network` | presentation, design system, Riverpod |
| **presentation** | Contrôleurs Riverpod (état) + écrans | domain, `__app___core`, design system | data, réseau, `get_it`, `go_router` |
| **core** | Briques transverses sans métier | autres core | features, apps, Riverpod |
| **app** | Injection de dépendances (`get_it`), `ProviderScope`, navigation (`go_router`), config | tout | — |

### Principes clés

1. **Le domain est pur Dart** : il ne connaît ni Flutter, ni HTTP.
2. **Les erreurs sont des valeurs** : chaque opération renvoie
   `Result<T>` (`Ok(valeur)` ou `Err(Failure)`), jamais d'exception métier.
3. **Les écrans sont réutilisables** : ils lisent leurs cas d'usage dans des
   providers que chaque app surcharge dans son `ProviderScope`, et signalent la
   navigation par callback (`onLoggedIn`). Chaque app décide où naviguer.
4. **`get_it` uniquement dans les apps** : les packages ne connaissent pas
   le service locator.
5. **Riverpod est l'unique gestionnaire d'état** : il est limité à la
   presentation et aux apps, et Bloc est refusé par `melos run check:architecture`.

### Flux d'une action (exemple : connexion)

```
LoginPage → LoginController → LoginUseCase (valide e-mail / mot de passe)
         → AuthRepository (contrat domain)
         → AuthRepositoryImpl (data) → AuthRemoteDataSource → ApiClient → API
         ← Result<User>  (401 converti en InvalidCredentialsFailure)
```

La feature auth parle à une API générique (`POST /auth/login`,
`GET /auth/me`, `POST /auth/logout`) : adaptez
`AuthRemoteDataSourceImpl` et `UserDto` à votre backend.

## 6. Qualité : ce qui bloque une Pull Request

| Contrôle | En local (hook) | En CI (job) |
|---|---|---|
| Code formaté (`dart format`) | pre-commit | `quality` |
| Lint strict (very_good_analysis + règles maison) | pre-commit | `quality` |
| Règles d'architecture entre couches | pre-commit | `quality` |
| Message / titre au format Conventional Commits | commit-msg | `pr-title` |
| Tests unitaires et widgets | — | `tests` (sur une branche : les packages touchés et leurs dépendants ; sur `develop` et `main` : tous) |
| Couverture ≥ 80 % par package | — | `tests` (les mêmes packages) |
| PR vers `main` uniquement depuis `develop` | — | `pr-target` |
| 1 approbation de revue | — | ruleset de la branche |

Processus : push → tests → pull request → revue → squash dans `develop` → merge
dans `main`. Les règles de chaque branche sont décrites dans
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md#8-garde-fous-qualité).

Format des commits :

```
feat(auth): ajoute la connexion par e-mail
fix: corrige le crash au démarrage
```

Types autorisés : `feat`, `fix`, `refactor`, `perf`, `test`, `docs`, `style`,
`build`, `ci`, `chore`, `revert`.

## 7. Ajouter une feature

1. Copier `packages/features/auth/` vers `packages/features/<feature>/` et
   renommer les packages `__app___<feature>_domain|data|presentation`.
2. Les ajouter dans la liste `workspace:` du `pubspec.yaml` racine.
3. Brancher la feature dans l'app (`lib/src/di/injection.dart`,
   `lib/src/router/app_router.dart`, et le `ProviderScope` de `lib/main.dart`).
4. `melos bootstrap` puis `melos run ci`.

## 8. Ajouter une application

1. Créer `apps/<nom>_app` (`pubspec.yaml` et `lib/`, en copiant `__app___app`), puis
   l'ajouter au `workspace:` et à `--exclude` du script `coverage:check`.
2. Générer les dossiers natifs, à versionner :
   `flutter create . --no-pub --org __ORG__ --project-name <nom>_app --platforms android,ios`,
   puis supprimer `pubspec.lock` et `test/widget_test.dart` s'ils ont été générés.
3. Écrire son `injection.dart`, son router et son `ProviderScope` : elle
   réutilise les mêmes cas d'usage et les mêmes écrans, et peut brancher une
   autre implémentation data.

## 9. Packages

| Package | Couche | Rôle |
|---|---|---|
| `apps/__app___app` | app | Application __DISPLAY_NAME__ : DI, navigation, configuration |
| `__app___core` | core | `Result`, `Failure`, `UseCase`, `SecureStore` |
| `__app___network` | core | `ApiClient` (Dio) → `Result` |
| `__app___design_system` | core | Thème, tokens, composants |
| `__app___auth_domain` | domain | `User`, `AuthRepository`, `LoginUseCase`, `LogoutUseCase`, `RestoreSessionUseCase` |
| `__app___auth_data` | data | `UserDto`, `AuthRemoteDataSource`, `AuthRepositoryImpl` |
| `__app___auth_presentation` | presentation | `LoginController`, `LoginPage`, `sessionProvider` |
| `__app___lints` | tooling | Règles de lint partagées |
| `__app___tooling` | tooling | Check d'architecture, seuil de couverture |
