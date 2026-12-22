# GenatorApp : créer une app Flutter en une commande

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

| Fichier | Rôle |
|---|---|
| `create_app.sh` | Le script : vérifications, `flutter create`, rendu, `pub get`, `dart fix`, format, contrôles, git |
| `scripts/genator.py` | Noms dérivés, rendu du modèle, tri des dépendances, ajustements Android et iOS |
| `template/` | Le monorepo modèle |
