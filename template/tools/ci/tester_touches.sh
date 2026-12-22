#!/usr/bin/env bash
# Les tests d'une branche de feature : les packages changés depuis
# la base commune avec develop, et ceux qui en dépendent. Une modification de
# la configuration commune (pubspec, analysis_options, CI, outils) relance
# tout. Sur develop et main, la CI lance tout (`melos run test`).
#
#   tools/ci/tester_touches.sh test        les tests de ces packages
#   tools/ci/tester_touches.sh couverture  le seuil de couverture, sur eux
#
# Seuls les commits comptent, comme pour `melos --diff` : committez d'abord.
# BASE=<ref> remplace la base commune avec origin/develop.
set -euo pipefail
cd "$(dirname "$0")/../.."

quoi=${1:?usage : tester_touches.sh test|couverture}
if [ -z "${BASE:-}" ]; then
  git fetch --quiet origin develop 2>/dev/null || true
  BASE=$(git merge-base origin/develop HEAD)
fi

# La configuration commune vaut pour tous les packages. La liste est lue
# d'abord : un échec de `git diff` arrête le script (set -e), et `grep -q`
# ne coupe pas son écriture, ce qui ferait échouer le tube (pipefail).
communs='^(pubspec\.(yaml|lock)|analysis_options\.yaml|\.fvmrc|\.github/|tools/)'
fichiers=$(git diff --name-only "$BASE" HEAD)
if printf '%s\n' "$fichiers" | grep -qE "$communs"; then
  echo "Configuration commune modifiée depuis develop : tous les packages."
  case $quoi in
    test) exec melos run test --no-select ;;
    couverture) exec melos run coverage:check ;;
  esac
fi

filtres=(--diff="$BASE" --include-dependents)
# Un échec de `melos list` arrête le script : il ne doit pas passer pour
# « rien à tester ». Seule une liste vraiment vide le dit.
liste=$(melos list "${filtres[@]}")
paquets=$(printf '%s\n' "$liste" | grep -E '^[a-z0-9_]+$' || true)
if [ -z "$paquets" ]; then
  echo "Aucun package changé depuis develop : rien à tester."
  exit 0
fi
echo "Packages changés depuis develop, et ceux qui en dépendent :"
echo "$paquets" | sed 's/^/  /'

# Les dépendants ajoutés par --include-dependents échappent aux autres
# filtres (--no-flutter compris) : on filtre donc sur la liste calculée.
scopes=()
for paquet in $paquets; do scopes+=(--scope="$paquet"); done

case $quoi in
  test)
    melos exec "${scopes[@]}" --no-flutter --dir-exists=test --fail-fast \
      -- dart run coverage:test_with_coverage
    # Un package Flutter à la fois, comme `melos run test:flutter`.
    melos exec "${scopes[@]}" --flutter --dir-exists=test --fail-fast -c 1 \
      -- flutter test --coverage --test-randomize-ordering-seed random
    ;;
  couverture)
    dart run __app___tooling:coverage_gate --min=80 --exclude=__app___app \
      --only="$(echo "$paquets" | paste -sd, -)"
    ;;
  *)
    echo "usage : tester_touches.sh test|couverture" >&2
    exit 64
    ;;
esac
