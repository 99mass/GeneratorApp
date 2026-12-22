# Contribuer à __DISPLAY_NAME__ Mobile

## Mise en place (une seule fois)

```bash
# 1. SDK Flutter à la version du projet (voir .fvmrc)
dart pub global activate fvm
fvm install            # installe la version de .fvmrc
fvm use                # crée .fvm/flutter_sdk (utilisé par VS Code)
fvm global __FLUTTER_VERSION__

# À faire une seule fois : FVM doit passer avant tout autre Flutter du PATH
# (Melos utilise le `dart` et le `flutter` du PATH, pas celui de .fvmrc).
echo 'export PATH="$HOME/fvm/default/bin:$PATH"' >> ~/.zshrc
exec zsh

# 2. Melos
dart pub global activate melos __MELOS_VERSION__

# 3. Dépendances + hooks git
melos bootstrap
melos run setup        # active .githooks (pre-commit, commit-msg), crée le .env
```

## Workflow

1. Partir de `develop` : `git switch -c feat/auth-reset-password`
2. Coder **dans le bon package** (voir `docs/ARCHITECTURE.md`).
3. Commits au format Conventional Commits :
   `feat(auth): ajoute la réinitialisation du mot de passe`
4. Avant de pousser, une fois les changements commités : `melos run ci:touches`,
   exactement ce que fait la CI sur une branche. La qualité porte sur tout ; les
   tests, sur les packages changés depuis `develop` et ceux qui en dépendent
   (tous si la configuration commune change : `pubspec`, `analysis_options`,
   CI, outils). `melos run ci` lance tous les tests, comme sur `develop`.
   `ci:touches` est un script bash : sous Windows, passer par WSL ou Git Bash,
   ou lancer `melos run ci`.
5. Pousser la branche : la CI (`quality`, `tests`) se lance à chaque push.
6. Ouvrir une PR vers `develop`, remplir le template. GitHub propose `main` par
   défaut : changer la branche cible. Titre = Conventional Commit (il devient le
   message du squash).
7. Merge **squash** une fois la CI verte et 1 approbation obtenue.

## Livraison vers `main`

1. Ouvrir une PR de `develop` vers `main` et la faire approuver. Une PR vers `main`
   qui ne vient pas de `develop` est refusée par le contrôle `pr-target`.
2. Merger avec **Create a merge commit**, seule méthode autorisée sur `main`.

## Commandes utiles

| Commande | Rôle |
|---|---|
| `melos run format` | Formate tout le code |
| `melos run fix` | Applique les corrections automatiques du linter |
| `melos run analyze` | Analyse statique (infos/warnings bloquants) |
| `melos run check:architecture` | Vérifie les règles entre couches |
| `melos run test` | Tous les tests avec couverture |
| `melos run coverage:check` | Seuil de couverture (80 %) |
| `melos run ci` | Tout ce qui précède, dans l'ordre de la CI (tous les tests, comme sur `develop`) |
| `melos run ci:touches` | La CI d'une branche : qualité complète, tests des packages touchés depuis `develop` |
| `melos exec --scope=__app___auth_domain -- dart test` | Tests d'un seul package |

## Règles non négociables (vérifiées par la CI)

- Code formaté par `dart format`, zéro info/warning d'analyse.
- Aucune dépendance interdite entre couches (domain pur Dart, presentation sans
  data, etc.).
- Chaque package a ses tests ; couverture ≥ 80 %.
- Pas de `print` (utiliser un logger), pas d'import de `src/` d'un autre package.
- Pas de `--no-verify` sauf urgence validée par le tech lead.

## Revue de code : ce que le reviewer vérifie

- La logique métier est dans un use case, pas dans un widget ni un contrôleur Riverpod.
- Les cas d'erreur sont gérés (`Err`) et testés.
- Les noms sont explicites, les API publiques documentées (`///`).
- Pas de duplication avec un composant du design system existant.
