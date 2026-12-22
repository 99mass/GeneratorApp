# Architecture __DISPLAY_NAME__ Mobile

> Document de référence. Toute évolution passe par une PR relue par le tech lead.

## 1. Principes

1. **Clean Architecture découpée en packages** : chaque couche est un package Dart
   distinct. Une dépendance interdite est refusée par le lint et par la
   vérification d'architecture : importer un package absent du `pubspec` est
   une erreur de `depend_on_referenced_packages` (`melos run analyze`), et le
   déclarer dans le `pubspec` est refusé par `melos run check:architecture`.
   Le compilateur, lui, ne l'arrête pas : un workspace pub résout tous les
   packages ensemble.
2. **Réutilisabilité multi-apps** : toute la logique vit dans `packages/`. Une
   app (`apps/*`) ne fait que *composer* : injection de dépendances, routing,
   configuration (environnement, URL d'API).
3. **Les dépendances pointent vers le domain.** Le domain ne connaît ni
   Flutter, ni HTTP, ni la base de données.
4. **Pas d'exceptions qui traversent les couches** : les erreurs sont des
   valeurs (`Result<T>` = `Ok` | `Err(Failure)`).
5. **Tout est automatisé** : format, lint, règles d'architecture, tests et
   couverture sont vérifiés en local (hooks git) et bloquants en PR (CI).

## 2. Arborescence

```
.
├── apps/
│   └── __app___app/                   # Application __DISPLAY_NAME__ : composition root
├── packages/
│   ├── __app___lints/                 # Règles de lint partagées
│   ├── core/
│   │   ├── __app___core/              # Result, Failure, UseCase (pur Dart)
│   │   ├── __app___network/           # ApiClient (Dio) -> Result
│   │   └── __app___design_system/     # Thème, tokens, composants UI
│   └── features/
│       └── auth/                      # Connexion, session, déconnexion
│           ├── __app___auth_domain/        # Entités, contrats, use cases
│           ├── __app___auth_data/          # DTO, data sources, repository impl
│           └── __app___auth_presentation/  # Riverpod + écrans
├── tools/
│   ├── ci/                            # Tests des packages touchés (CI d'une branche)
│   └── __app___tooling/               # Check d'architecture, seuil de couverture
├── .githooks/                         # pre-commit, commit-msg
├── .github/                           # CI, template de PR, CODEOWNERS
└── pubspec.yaml                       # Workspace pub + config Melos
```

## 3. Graphe de dépendances autorisé

```mermaid
graph TD
  APP[apps/*] --> PRES[feature_presentation]
  APP --> DATA[feature_data]
  APP --> DOM[feature_domain]
  APP --> CORE[core/*]

  PRES --> DOM
  PRES --> DS[__app___design_system]
  PRES --> BC[__app___core]

  DATA --> DOM
  DATA --> NET[__app___network]
  DATA --> BC

  DOM --> BC
  NET --> BC
```

| Depuis ↓ / Vers → | core pur Dart | design_system | network | domain (même feature) | domain (autre feature) | data | presentation | app |
|---|---|---|---|---|---|---|---|---|
| **core**          | ✅ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |
| **domain**        | ✅ | ❌ | ❌ | — | ✅ | ❌ | ❌ | ❌ |
| **data**          | ✅ | ❌ | ✅ | ✅ | ❌ | ❌ | ❌ | ❌ |
| **presentation**  | ✅ | ✅ | ❌ | ✅ | ✅ | ❌ | ❌ | ❌ |
| **app**           | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ❌ |

Dépendances externes interdites (vérifiées automatiquement) :

| Couche | Interdit |
|---|---|
| domain | `flutter`, `dio`, `http`, `riverpod`, `flutter_riverpod`, `hooks_riverpod`, `bloc`, `flutter_bloc`, `get_it`, `go_router`, `shared_preferences`, `drift`, `sqlite3` ; imports `dart:io`, `dart:ui`, `package:flutter/…` |
| data | `riverpod`, `flutter_riverpod`, `hooks_riverpod`, `bloc`, `flutter_bloc`, `go_router`, `get_it`, `material_ui` |
| presentation | `dio`, `http`, `bloc`, `flutter_bloc`, `get_it`, `go_router`, `drift`, `sqlite3` |
| core | `riverpod`, `flutter_riverpod`, `hooks_riverpod`, `bloc`, `flutter_bloc`, `get_it`, `go_router` |
| app | `bloc`, `flutter_bloc` |

Et pour toutes les couches : interdiction d'importer le `src/` d'un autre package
(seule l'API publique exportée par `lib/<package>.dart` est utilisable).

Les règles vivent dans `tools/__app___tooling/lib/src/rules.dart` ; elles se
lancent avec `melos run check:architecture` (et le hook pre-commit).

## 4. Rôle de chaque couche

### Domain (`__app___<feature>_domain`) — pur Dart
- **Entités** : objets métier immuables (`Equatable`).
- **Contrats de repository** : `abstract interface class AuthRepository`.
- **Use cases** : une classe = une action métier, méthode `call`, renvoie
  `Future<Result<T>>`. C'est ici que vivent les **règles métier**
  (ex. validation de l'e-mail dans `LoginUseCase`).
- **Failures spécifiques** : `InvalidCredentialsFailure extends Failure`.

### Data (`__app___<feature>_data`)
- **DTO** : mapping JSON ⇄ objet, conversion `toDomain()`.
- **Data sources** : remote (API via `ApiClient`), local (cache, stockage).
- **Repository impl** : implémente le contrat du domain, convertit DTO → entités
  et échecs techniques → échecs métier (`401` → `InvalidCredentialsFailure`).

### Presentation (`__app___<feature>_presentation`)
- **State management : Riverpod** (`flutter_riverpod`, sans génération de code).
  Un écran = un `Notifier` exposé par un provider `autoDispose` : l'état est
  libéré quand l'écran disparaît.
- **Providers de use case** : déclarés ici sans implémentation
  (ex. `loginUseCaseProvider`) ; chaque app **doit** les surcharger, sinon leur
  lecture échoue avec un message explicite.
- **Pages** : lisent l'état via `ref` et exposent la navigation par **callbacks**
  (`onLoggedIn`). Elles ne connaissent ni les routes de l'app ni `get_it`
  → réutilisables telles quelles dans une autre app.

### App (`apps/<app>`)
- `di/injection.dart` : seul endroit où `get_it` est utilisé ; branche
  `AuthRepositoryImpl` sur `AuthRepository`, et `useCaseOverrides()` liste les
  surcharges des providers de use case.
- `main.dart` : `ProviderScope` qui surcharge les providers de use case avec
  les instances fournies par `get_it`.
- `router/` : `go_router`, décide où naviguer après chaque callback, et
  redirige selon la session (`redirectFor`) : démarrage → connexion ou
  accueil.
- Configuration : fichier `.env` (copie de `.env.example`), lu par `AppConfig`.
- Erreurs non attrapées : `main.dart` pose `poserJournalDesErreurs`
  (`FlutterError.onError`, `PlatformDispatcher.onError`). Le journal
  (`dart:developer`) ne garde que le type de l'erreur et la pile, jamais
  son message. Aucun outil de remontée des plantages n'est branché : il se
  branchera par le paramètre `remontee`, et devra retirer les données
  personnelles avant tout envoi.

## 5. Conventions de code

- Nommage des packages : `__app___<nom>` ; features : `__app___<feature>_<couche>` ;
  apps : `<nom>_app`.
- Un package expose **un** fichier public `lib/<package>.dart` qui exporte
  `src/…`. Tout le reste est privé.
- Imports `package:` uniquement (pas d'imports relatifs dans `lib/`).
- Erreurs : jamais de `throw` pour un cas métier ; renvoyer `Err(Failure)`.
- Tests : `test/` miroir de `lib/`, mocks avec `mocktail`, contrôleurs avec
  `ProviderContainer.test`, écrans dans un `ProviderScope` dont les use cases sont
  surchargés. Seuil de couverture : **80 % par package** (apps exclues).
- Strings UI : à externaliser via `flutter_localizations`/ARB dès la 2ᵉ langue.

## 6. Ajouter une feature

1. Créer `packages/features/<feature>/__app___<feature>_{domain,data,presentation}`
   (copier `auth` comme modèle).
2. Les ajouter dans `workspace:` du `pubspec.yaml` racine.
3. Chaque package : `resolution: workspace`, `publish_to: none`,
   `analysis_options.yaml` qui inclut `__app___lints`, un dossier `test/`.
4. Brancher la feature dans l'app (`injection.dart`, `app_router.dart`, et le
   `ProviderScope` de `main.dart`).
5. `melos run ci` doit passer.

## 7. Ajouter une app

1. Créer `apps/<nom>_app` (voir le README), l'ajouter au `workspace:`.
2. Dépendre des packages features/core nécessaires.
3. Écrire son propre `injection.dart`, son router et son `ProviderScope` : elle
   peut brancher une autre implémentation data (ex. un autre backend) sur les
   mêmes use cases et les mêmes écrans.
4. Ajouter `<nom>_app` à `--exclude` dans le script `coverage:check`.

## 8. Garde-fous qualité

| Contrôle | Local | CI (bloquant en PR) |
|---|---|---|
| Format (`dart format`) | pre-commit | `quality` |
| Lint strict (`very_good_analysis` + règles maison, infos = erreurs) | pre-commit | `quality` |
| Règles d'architecture (`__app___tooling`) | pre-commit | `quality` |
| Message de commit Conventional Commits | commit-msg | `pr-title` |
| PR vers `main` uniquement depuis `develop` | — | `pr-target` |
| Tests unitaires + widgets | `melos run test:touches` (branche), `melos run test` (tous) | `tests` |
| Couverture ≥ 80 % par package | `melos run coverage:check:touches`, `melos run coverage:check` | `tests` |
| Construction de l'app, sans signature (APK de debug, iOS `--no-codesign`) | `flutter build apk --debug`, `flutter build ios --no-codesign` | `build-android`, `build-ios` |
| Revue de code (1 approbation, CODEOWNERS) | — | ruleset de la branche |

Processus : push → tests → pull request → revue → squash dans `develop` → merge
dans `main`. `quality`, `tests`, `build-android` et `build-ios` tournent à
chaque push ; `pr-title` et `pr-target` tournent sur la pull request. La
commande de release (obfusquée, symboles gardés) est dans le README de l'app.

Sur une branche de feature, `tests` ne lance que les packages changés depuis la
base commune avec `develop`, et ceux qui en dépendent (`tools/ci/tester_touches.sh`,
`melos --diff --include-dependents`) ; le seuil de couverture porte sur eux. Une
modification de la configuration commune (`pubspec`, `analysis_options`, CI,
`tools/`) relance tout. Sur `develop` et `main`, `tests` lance tout : ce qu'une
branche n'a pas testé l'est à la fusion, et la branche doit être à jour avec
`develop` pour fusionner.

Règles des branches à créer sur GitHub (Settings → Rules → Rulesets, sans
contournement possible) :

| Branche | Merge | Contrôles obligatoires | Branche à jour exigée | Historique linéaire |
|---|---|---|---|---|
| `develop` | Squash | `pr-title`, `quality`, `tests` | Oui | Oui |
| `main` | Merge commit | `pr-title`, `pr-target`, `quality`, `tests` | Non | Non |

Sur les deux branches : pull request obligatoire, 1 approbation annulée à chaque
nouveau push, conversations résolues, suppression et force-push interdits.

## 9. Décisions (ADR courts)

| # | Décision | Raison |
|---|---|---|
| 1 | Monorepo **Melos + pub workspaces** | Une seule résolution de dépendances, scripts partagés, filtrage par package. |
| 2 | **Un package par couche et par feature** | La séparation est garantie par le lint et la vérification d'architecture (bloquants en CI), pas seulement par la discipline. |
| 3 | **Riverpod** (pas de Bloc/Cubit) | État testable sans widget (`ProviderContainer`), surcharge simple des dépendances par app et en test. Bloc est refusé par le check d'architecture pour éviter deux approches en parallèle. |
| 4 | **get_it** uniquement dans les apps | Les packages restent sans service locator → réutilisables et testables. |
| 5 | **go_router** dans les apps, callbacks dans les features | Les features ignorent la navigation de l'app qui les héberge. |
| 6 | **`Result<T>` scellé** maison plutôt que `dartz`/`fpdart` | Pattern matching Dart 3 natif, zéro dépendance. |
| 7 | **`material_ui`** (package) plutôt que `package:flutter/material.dart` | Depuis Flutter 3.47, Material est découplé du SDK ; l'import historique est gelé. |
| 8 | **very_good_analysis** + `--fatal-infos` | Lint strict, maintenu, adopté largement. |
| 9 | Version Flutter épinglée (`.fvmrc` + CI + Codemagic) | Tout le monde compile avec le même SDK. Melos utilise le `dart` du `PATH` : le SDK FVM doit y être prioritaire (voir README). |
| 10 | Préfixe `__app___` pour tous les packages | Tout le code porte le nom du produit. Le préfixe est vérifié par `melos run check:architecture`. |
| 11 | Décisions de l'app : [ADR 0001](adr/0001-architecture-mobile.md) | Configuration, session, stockage : à compléter au fil du projet. |
