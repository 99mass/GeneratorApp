#!/usr/bin/env bash
# Crée un monorepo Flutter complet à partir du modèle template/ :
# Clean Architecture en packages, Melos + pub workspaces, lint strict,
# vérification d'architecture, hooks git, CI GitHub, Codemagic, docs.
#
#   ./create_app.sh "Bleom Pay"
#   ./create_app.sh --help
#
# Compatible avec le bash 3.2 de macOS.
set -euo pipefail

# ---------------------------------------------------------------------------
# Valeurs par défaut
# ---------------------------------------------------------------------------
DEFAULT_ORG="com.agiltym"
DEFAULT_FLUTTER_VERSION="3.47.2"
DEFAULT_MELOS_VERSION="8.9.0"
DEFAULT_API_PROD="https://api.example.com"
DEFAULT_API_STAGING="https://api-staging.example.com"
DEFAULT_API_DEV="https://api-dev.example.com"

# ---------------------------------------------------------------------------
# Affichage
# ---------------------------------------------------------------------------
if [ -t 1 ]; then
  GRAS=$'\033[1m'; VERT=$'\033[32m'; JAUNE=$'\033[33m'; ROUGE=$'\033[31m'
  GRIS=$'\033[2m'; RAZ=$'\033[0m'
else
  GRAS=""; VERT=""; JAUNE=""; ROUGE=""; GRIS=""; RAZ=""
fi

ETAPE=0
ETAPES=9
etape() {
  ETAPE=$((ETAPE + 1))
  printf '\n%s[%d/%d] %s%s\n' "$GRAS" "$ETAPE" "$ETAPES" "$1" "$RAZ"
}
info() { printf '  %s\n' "$1"; }
ok() { printf '  %s✓%s %s\n' "$VERT" "$RAZ" "$1"; }
avertir() { printf '  %s!%s %s\n' "$JAUNE" "$RAZ" "$1" >&2; }
erreur() {
  printf '%sERREUR :%s %s\n' "$ROUGE" "$RAZ" "$1" >&2
  exit 1
}

usage() {
  cat <<EOF
Crée un monorepo Flutter complet (Clean Architecture, Melos, CI, Codemagic).

Usage : $(basename "$0") "Nom de l'app" [options]

Le nom est celui affiché sous l'icône (ex. "Bleom Pay"). Tout le reste en
est déduit : préfixe des packages (bleom_pay), classes (BleomPay…),
identifiant iOS et Android (com.agiltym.bleompay), dossier (BleomPayMobile).

Options :
  --prefix <prefixe>     Préfixe des packages, en snake_case (défaut : déduit du nom)
  --org <org>            Organisation de l'identifiant (défaut : $DEFAULT_ORG)
  --bundle-id <id>       Identifiant iOS et Android (défaut : <org>.<prefixe sans _>)
  --output <dossier>     Dossier à créer (défaut : ./<NomPascal>Mobile)
  --github <owner/repo>  Dépôt GitHub du projet (URL Melos, commande de création)
  --api-prod <url>       API de production   (défaut : $DEFAULT_API_PROD)
  --api-staging <url>    API de recette      (défaut : $DEFAULT_API_STAGING)
  --api-dev <url>        API de dev          (défaut : $DEFAULT_API_DEV)
  --flutter <version>    Version de Flutter épinglée (défaut : $DEFAULT_FLUTTER_VERSION)
  --melos <version>      Version de Melos (défaut : $DEFAULT_MELOS_VERSION)
  --no-git               Ne pas initialiser le dépôt git
  --skip-checks          Ne pas lancer l'analyse ni la vérification d'architecture
  --ci                   Lancer tout le pipeline à la fin (melos run ci : tests, couverture)
  -h, --help             Afficher cette aide

Exemples :
  $(basename "$0") "Bleom Pay"
  $(basename "$0") "Bleom Pay" --github APP-INSURANCE/BleomPayMobile \\
      --api-prod https://api.bleompay.io --ci
EOF
}

# ---------------------------------------------------------------------------
# Emplacement du générateur (suit les liens symboliques : ~/bin/create-flutter-app)
# ---------------------------------------------------------------------------
SOURCE="${BASH_SOURCE[0]}"
while [ -L "$SOURCE" ]; do
  DIR="$(cd -P "$(dirname "$SOURCE")" && pwd)"
  SOURCE="$(readlink "$SOURCE")"
  case "$SOURCE" in /*) ;; *) SOURCE="$DIR/$SOURCE" ;; esac
done
GENATOR_DIR="$(cd -P "$(dirname "$SOURCE")" && pwd)"
TEMPLATE_DIR="$GENATOR_DIR/template"
HELPER="$GENATOR_DIR/scripts/genator.py"

# ---------------------------------------------------------------------------
# Arguments
# ---------------------------------------------------------------------------
APP_NAME=""
PREFIX=""
ORG="$DEFAULT_ORG"
BUNDLE_ID=""
OUTPUT=""
GITHUB_REPO=""
API_PROD="$DEFAULT_API_PROD"
API_STAGING="$DEFAULT_API_STAGING"
API_DEV="$DEFAULT_API_DEV"
FLUTTER_VERSION="$DEFAULT_FLUTTER_VERSION"
MELOS_VERSION="$DEFAULT_MELOS_VERSION"
WITH_GIT=1
WITH_CHECKS=1
WITH_CI=0

valeur() {
  # valeur <option> <nombre d'arguments restants> <argument suivant>
  if [ "$2" -lt 2 ] || [ -z "$3" ]; then
    erreur "l'option $1 attend une valeur (voir --help)."
  fi
}

while [ $# -gt 0 ]; do
  case "$1" in
    -h | --help) usage; exit 0 ;;
    --prefix) valeur "$1" $# "${2:-}"; PREFIX="$2"; shift 2 ;;
    --org) valeur "$1" $# "${2:-}"; ORG="$2"; shift 2 ;;
    --bundle-id) valeur "$1" $# "${2:-}"; BUNDLE_ID="$2"; shift 2 ;;
    --output) valeur "$1" $# "${2:-}"; OUTPUT="$2"; shift 2 ;;
    --github) valeur "$1" $# "${2:-}"; GITHUB_REPO="$2"; shift 2 ;;
    --api-prod) valeur "$1" $# "${2:-}"; API_PROD="$2"; shift 2 ;;
    --api-staging) valeur "$1" $# "${2:-}"; API_STAGING="$2"; shift 2 ;;
    --api-dev) valeur "$1" $# "${2:-}"; API_DEV="$2"; shift 2 ;;
    --flutter) valeur "$1" $# "${2:-}"; FLUTTER_VERSION="$2"; shift 2 ;;
    --melos) valeur "$1" $# "${2:-}"; MELOS_VERSION="$2"; shift 2 ;;
    --no-git) WITH_GIT=0; shift ;;
    --skip-checks) WITH_CHECKS=0; shift ;;
    --ci) WITH_CI=1; shift ;;
    -*) erreur "option inconnue : $1 (voir --help)." ;;
    *)
      if [ -n "$APP_NAME" ]; then
        erreur "un seul nom d'app attendu (« $APP_NAME », puis « $1 ») : mettez le nom entre guillemets."
      fi
      APP_NAME="$1"
      shift
      ;;
  esac
done

if [ -z "$APP_NAME" ]; then
  if [ -t 0 ]; then
    printf "Nom de l'app (ex. Bleom Pay) : "
    read -r APP_NAME
  fi
  [ -n "$APP_NAME" ] || { usage >&2; exit 1; }
fi

# ---------------------------------------------------------------------------
# 1. Vérifications
# ---------------------------------------------------------------------------
etape "Vérifications"

[ -d "$TEMPLATE_DIR" ] || erreur "modèle introuvable : $TEMPLATE_DIR"
command -v python3 >/dev/null 2>&1 \
  || erreur "python3 introuvable (macOS : xcode-select --install)."

# Noms dérivés : DISPLAY_NAME, APP_SNAKE, APP_PASCAL, APP_CAMEL, APP_UPPER,
# APP_KEBAB, APP_COMPACT.
if [ -n "$PREFIX" ]; then
  NOMS="$(python3 "$HELPER" names --name "$APP_NAME" --prefix "$PREFIX")" || exit 1
else
  NOMS="$(python3 "$HELPER" names --name "$APP_NAME")" || exit 1
fi
eval "$NOMS"

[ -n "$BUNDLE_ID" ] || BUNDLE_ID="$ORG.$APP_COMPACT"
python3 "$HELPER" check-bundle-id "$BUNDLE_ID" || exit 1
BUNDLE_ORG="${BUNDLE_ID%.*}"
BUNDLE_LAST="${BUNDLE_ID##*.}"

verifier_url() {
  # https obligatoire, sauf pour l'API de dev (http accepté, comme AppConfig).
  local nom="$1" url="$2" motif='^https://[A-Za-z0-9.-]+(:[0-9]+)?(/[A-Za-z0-9._~/-]*)?$'
  [ "$nom" = "dev" ] && motif='^https?://[A-Za-z0-9.-]+(:[0-9]+)?(/[A-Za-z0-9._~/-]*)?$'
  if ! printf '%s' "$url" | grep -Eq "$motif"; then
    erreur "URL d'API $nom invalide : « $url » (attendu : https://hote[:port][/chemin])."
  fi
}
verifier_url prod "$API_PROD"
verifier_url staging "$API_STAGING"
verifier_url dev "$API_DEV"

if [ -n "$GITHUB_REPO" ]; then
  printf '%s' "$GITHUB_REPO" | grep -Eq '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' \
    || erreur "--github attend owner/repo (ex. APP-INSURANCE/BleomPayMobile)."
  REPO_URL="https://github.com/$GITHUB_REPO"
else
  REPO_URL="https://github.com/A-RENSEIGNER/${APP_PASCAL}Mobile"
fi

printf '%s' "$FLUTTER_VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' \
  || erreur "--flutter attend une version X.Y.Z (reçu : $FLUTTER_VERSION)."
printf '%s' "$MELOS_VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' \
  || erreur "--melos attend une version X.Y.Z (reçu : $MELOS_VERSION)."

[ -n "$OUTPUT" ] || OUTPUT="$PWD/${APP_PASCAL}Mobile"
case "$OUTPUT" in /*) ;; *) OUTPUT="$PWD/$OUTPUT" ;; esac
if [ -e "$OUTPUT" ]; then
  [ -d "$OUTPUT" ] || erreur "$OUTPUT existe et n'est pas un dossier."
  if [ -n "$(ls -A "$OUTPUT")" ]; then
    erreur "$OUTPUT existe déjà et n'est pas vide : choisissez un autre --output."
  fi
fi

# Flutter : celui du PATH s'il a la bonne version, sinon celui de FVM.
FLUTTER="$(command -v flutter || true)"
version_flutter() {
  "$1" --version --machine 2>/dev/null \
    | python3 -c 'import json, sys; d = json.load(sys.stdin); print(d["frameworkVersion"], d["dartSdkVersion"].split()[0])'
}
FVM_FLUTTER="${FVM_CACHE_PATH:-$HOME/fvm}/versions/$FLUTTER_VERSION/bin/flutter"
if [ -n "$FLUTTER" ] && [ "$(version_flutter "$FLUTTER" | cut -d' ' -f1)" = "$FLUTTER_VERSION" ]; then
  :
elif [ -x "$FVM_FLUTTER" ]; then
  FLUTTER="$FVM_FLUTTER"
elif [ -n "$FLUTTER" ]; then
  avertir "Flutter $FLUTTER_VERSION introuvable : utilisation de $(version_flutter "$FLUTTER" | cut -d' ' -f1) ($FLUTTER)."
  avertir "Installez la bonne version : fvm install $FLUTTER_VERSION"
else
  erreur "flutter introuvable. Installez FVM puis : fvm install $FLUTTER_VERSION && fvm global $FLUTTER_VERSION"
fi
FLUTTER_BIN="$(cd -P "$(dirname "$FLUTTER")" && pwd)"
DART="$FLUTTER_BIN/dart"
read -r FLUTTER_ICI DART_ICI <<EOF
$(version_flutter "$FLUTTER")
EOF
DART_MAJ="$(echo "$DART_ICI" | cut -d. -f1)"
DART_MIN="$(echo "$DART_ICI" | cut -d. -f2)"
if [ "$DART_MAJ" -lt 3 ] || { [ "$DART_MAJ" -eq 3 ] && [ "$DART_MIN" -lt 13 ]; }; then
  erreur "Dart $DART_ICI trop ancien : le modèle demande Dart 3.13 (Flutter 3.47) ou plus."
fi

if [ "$WITH_GIT" = 1 ]; then
  command -v git >/dev/null 2>&1 || erreur "git introuvable (ou passez --no-git)."
fi
MELOS="$(command -v melos || true)"
if [ "$WITH_CI" = 1 ] && [ -z "$MELOS" ]; then
  erreur "melos introuvable, nécessaire pour --ci : dart pub global activate melos $MELOS_VERSION"
fi

info "App              : $DISPLAY_NAME"
info "Préfixe          : $APP_SNAKE (classes ${APP_PASCAL}Colors, ${APP_PASCAL}Theme…)"
info "Identifiant      : $BUNDLE_ID (iOS et Android)"
info "Dossier          : $OUTPUT"
info "Flutter          : $FLUTTER_ICI, Dart $DART_ICI ($FLUTTER)"
ok "Paramètres valides"

# ---------------------------------------------------------------------------
# Dossier temporaire, et message clair si le script s'arrête en route
# ---------------------------------------------------------------------------
TMP="$(mktemp -d "${TMPDIR:-/tmp}/genator.XXXXXX")"
LOG="$TMP/commande.log"
TERMINE=0
CREE=0
fin() {
  local statut=$?
  if [ "$TERMINE" != 1 ] && [ "$CREE" = 1 ]; then
    printf '\n%sLa création s'"'"'est arrêtée : %s est incomplet.%s\n' "$ROUGE" "$OUTPUT" "$RAZ" >&2
    printf 'Supprimez-le avant de relancer : rm -rf "%s"\n' "$OUTPUT" >&2
  fi
  rm -rf "$TMP"
  exit "$statut"
}
trap fin EXIT

# silencieux <description> <commande…> : n'affiche la sortie qu'en cas d'échec.
silencieux() {
  local description="$1"
  shift
  if ! "$@" >"$LOG" 2>&1; then
    cat "$LOG" >&2
    erreur "$description a échoué (sortie ci-dessus)."
  fi
}

APP_DIR="$OUTPUT/apps/${APP_SNAKE}_app"

# ---------------------------------------------------------------------------
# 2. Dossiers natifs (flutter create)
# ---------------------------------------------------------------------------
etape "Dossiers natifs Android et iOS (flutter create)"

# Le dernier segment de l'identifiant sert de nom au projet temporaire : iOS
# et Android reçoivent alors exactement le même identifiant.
silencieux "flutter create" "$FLUTTER" create \
  --org "$BUNDLE_ORG" \
  --project-name "$BUNDLE_LAST" \
  --platforms android,ios \
  --template app \
  --no-pub \
  "$TMP/natif"

mkdir -p "$APP_DIR"
CREE=1
cp -R "$TMP/natif/android" "$TMP/natif/ios" "$APP_DIR/"
cp "$TMP/natif/.metadata" "$TMP/natif/.gitignore" "$APP_DIR/"
rm -f "$APP_DIR"/android/*.iml "$APP_DIR/android/local.properties"
ok "android/ et ios/ générés pour $BUNDLE_ID"

# ---------------------------------------------------------------------------
# 3. Modèle
# ---------------------------------------------------------------------------
etape "Monorepo (packages, app, outils, CI, Codemagic, docs)"

MOIS=(janvier février mars avril mai juin juillet août septembre octobre novembre décembre)
DATE_FR="$((10#$(date +%d))) ${MOIS[$((10#$(date +%m) - 1))]} $(date +%Y)"

python3 "$HELPER" render \
  --template "$TEMPLATE_DIR" \
  --output "$OUTPUT" \
  --var "app=$APP_SNAKE" \
  --var "App=$APP_PASCAL" \
  --var "APP=$APP_UPPER" \
  --var "appCamel=$APP_CAMEL" \
  --var "appKebab=$APP_KEBAB" \
  --var "DISPLAY_NAME=$DISPLAY_NAME" \
  --var "ORG=$BUNDLE_ORG" \
  --var "BUNDLE_ID=$BUNDLE_ID" \
  --var "FLUTTER_VERSION=$FLUTTER_VERSION" \
  --var "MELOS_VERSION=$MELOS_VERSION" \
  --var "REPO_URL=$REPO_URL" \
  --var "API_PROD=$API_PROD" \
  --var "API_STAGING=$API_STAGING" \
  --var "API_DEV=$API_DEV" \
  --var "DATE=$DATE_FR" \
  | sed 's/^/  /'

python3 "$HELPER" sort-pubspecs --root "$OUTPUT"

python3 "$HELPER" native \
  --app-dir "$APP_DIR" \
  --display-name "$DISPLAY_NAME" \
  --bundle-name "${APP_SNAKE}_app" \
  | sed 's/^/  /'
if command -v plutil >/dev/null 2>&1; then
  silencieux "plutil (projet Xcode)" plutil -lint "$APP_DIR/ios/Runner.xcodeproj/project.pbxproj"
  silencieux "plutil (Info.plist)" plutil -lint "$APP_DIR/ios/Runner/Info.plist"
  silencieux "plutil (PrivacyInfo)" plutil -lint "$APP_DIR/ios/Runner/PrivacyInfo.xcprivacy"
fi
ok "Nom affiché, permission réseau et manifeste de confidentialité posés"

cp "$APP_DIR/.env.example" "$APP_DIR/.env"
ok "apps/${APP_SNAKE}_app/.env créé depuis .env.example (ignoré par git)"

# ---------------------------------------------------------------------------
# 4. SDK du projet (FVM)
# ---------------------------------------------------------------------------
etape "SDK Flutter du projet (FVM)"
if command -v fvm >/dev/null 2>&1; then
  if [ -x "$FVM_FLUTTER" ]; then
    if (cd "$OUTPUT" && fvm use "$FLUTTER_VERSION" --force --skip-pub-get --skip-setup >"$LOG" 2>&1); then
      ok ".fvm/ lié à Flutter $FLUTTER_VERSION (utilisé par VS Code)"
    else
      avertir "fvm use a échoué : lancez « fvm use » dans le projet."
    fi
  else
    avertir "Flutter $FLUTTER_VERSION absent de FVM : lancez « fvm install » puis « fvm use » dans le projet."
  fi
else
  avertir "FVM absent : .fvmrc épingle Flutter $FLUTTER_VERSION (dart pub global activate fvm)."
fi

# ---------------------------------------------------------------------------
# 5. Dépendances
# ---------------------------------------------------------------------------
etape "Dépendances du workspace (pub get)"
silencieux "flutter pub get" bash -c "cd \"\$1\" && \"\$2\" pub get" _ "$OUTPUT" "$FLUTTER"
ok "Dépendances résolues (pubspec.lock à la racine)"

# ---------------------------------------------------------------------------
# 6. Corrections automatiques et format
# ---------------------------------------------------------------------------
etape "Corrections automatiques et format"
# Le préfixe change l'ordre alphabétique des imports : dart fix le remet
# d'aplomb, puis dart format.
silencieux "dart fix" bash -c "cd \"\$1\" && \"\$2\" fix --apply" _ "$OUTPUT" "$DART"
silencieux "dart format" bash -c "cd \"\$1\" && \"\$2\" format ." _ "$OUTPUT" "$DART"
ok "Code corrigé et formaté"

# ---------------------------------------------------------------------------
# 7. Vérifications du projet généré
# ---------------------------------------------------------------------------
etape "Vérifications (analyse, architecture)"
if [ "$WITH_CHECKS" = 1 ]; then
  silencieux "flutter analyze" bash -c \
    "cd \"\$1\" && \"\$2\" analyze --fatal-infos --fatal-warnings" _ "$OUTPUT" "$FLUTTER"
  ok "Analyse statique : aucun problème"
  silencieux "check d'architecture" bash -c \
    "cd \"\$1\" && \"\$2\" run \"\$3\"_tooling:architecture_check" _ "$OUTPUT" "$DART" "$APP_SNAKE"
  ok "Règles d'architecture respectées"
else
  info "Ignorées (--skip-checks)"
fi

# ---------------------------------------------------------------------------
# 8. Pipeline complet (optionnel)
# ---------------------------------------------------------------------------
etape "Pipeline complet (melos run ci)"
if [ "$WITH_CI" = 1 ]; then
  # Melos prend le flutter et le dart du PATH : ceux du projet en premier.
  if ! (cd "$OUTPUT" && PATH="$FLUTTER_BIN:$PATH" "$MELOS" run ci); then
    erreur "melos run ci a échoué (sortie ci-dessus)."
  fi
  ok "Format, analyse, architecture, tests et couverture ≥ 80 % : tout est vert"
else
  info "Non lancé (ajoutez --ci, ou plus tard : melos run ci)"
fi

# ---------------------------------------------------------------------------
# 9. Dépôt git
# ---------------------------------------------------------------------------
etape "Dépôt git"
COMMIT_FAIT=0
if [ "$WITH_GIT" = 1 ]; then
  (
    cd "$OUTPUT"
    git init -q
    git symbolic-ref HEAD refs/heads/main
    git add -A
  )
  if [ -n "$(cd "$OUTPUT" && git config user.email || true)" ]; then
    (
      cd "$OUTPUT"
      git commit -q -m "chore: initialise le monorepo $DISPLAY_NAME"
      git branch develop
      git switch -q develop 2>/dev/null || git checkout -q develop
    )
    COMMIT_FAIT=1
    ok "Commit initial sur main, branche develop créée et active"
  else
    avertir "git user.email non configuré : fichiers indexés, commit à faire à la main."
  fi
  (cd "$OUTPUT" && git config core.hooksPath .githooks)
  ok "Hooks actifs (pre-commit : format, analyse, architecture ; commit-msg : Conventional Commits)"
else
  info "Ignoré (--no-git) ; plus tard : git init, puis melos run setup"
fi

TERMINE=1

# ---------------------------------------------------------------------------
# Résumé
# ---------------------------------------------------------------------------
REL_OUTPUT="$OUTPUT"
case "$OUTPUT" in "$PWD"/*) REL_OUTPUT="${OUTPUT#"$PWD"/}" ;; esac

printf '\n%s%s✓ %s est prêt dans %s%s\n' "$GRAS" "$VERT" "$DISPLAY_NAME" "$OUTPUT" "$RAZ"
cat <<EOF

  Packages      : ${APP_SNAKE}_core, ${APP_SNAKE}_network, ${APP_SNAKE}_design_system,
                  ${APP_SNAKE}_auth_{domain,data,presentation}, ${APP_SNAKE}_lints, ${APP_SNAKE}_tooling
  App           : apps/${APP_SNAKE}_app ($BUNDLE_ID)

${GRAS}Lancer l'app${RAZ}
  cd "$REL_OUTPUT"
  melos bootstrap
  cd apps/${APP_SNAKE}_app && flutter run

${GRAS}Vérifier tout le pipeline${RAZ}
  melos run ci

${GRAS}À compléter${RAZ}
EOF
API_EXEMPLES=""
[ "$API_PROD" = "$DEFAULT_API_PROD" ] && API_EXEMPLES="$API_EXEMPLES prod"
[ "$API_STAGING" = "$DEFAULT_API_STAGING" ] && API_EXEMPLES="$API_EXEMPLES staging"
[ "$API_DEV" = "$DEFAULT_API_DEV" ] && API_EXEMPLES="$API_EXEMPLES dev"
if [ -n "$API_EXEMPLES" ]; then
  echo "  - URL d'API restées en exemple (example.com) :$API_EXEMPLES"
  echo "    dans apps/${APP_SNAKE}_app/.env.example, codemagic.yaml, README.md,"
  echo "    docs/publication-ios.md (ou relancez avec --api-prod, --api-staging, --api-dev)"
fi
echo "  - .github/CODEOWNERS : vos équipes GitHub"
if [ -n "$GITHUB_REPO" ]; then
  echo "  - Créer le dépôt GitHub et pousser :"
  echo "      gh repo create $GITHUB_REPO --private --source . --remote origin"
  echo "      git push -u origin main develop"
else
  echo "  - pubspec.yaml racine, melos.repository : l'URL du dépôt GitHub"
fi
echo "  - Règles des branches main et develop : docs/ARCHITECTURE.md §8"
echo "  - Codemagic (TestFlight, Play Store) : docs/publication-ios.md, docs/publication-android.md"
if [ "$WITH_GIT" = 1 ] && [ "$COMMIT_FAIT" = 0 ]; then
  echo "  - Commit initial : git commit -m \"chore: initialise le monorepo $DISPLAY_NAME\""
fi
echo
