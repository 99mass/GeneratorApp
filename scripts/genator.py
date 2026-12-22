#!/usr/bin/env python3
"""Outils de create_app.sh : noms dérivés, rendu du modèle, ajustements natifs.

Appelé par create_app.sh, pas directement. Compatible Python 3.9 (celui de
macOS) : aucune dépendance hors de la bibliothèque standard.
"""

import argparse
import os
import re
import shlex
import shutil
import sys
import unicodedata

# Les jetons du modèle (dossier template/). Une seule expression : chaque
# jeton est remplacé en une passe, sans dépendre d'un ordre de remplacement.
# `__app___app` donne `<prefixe>_app` : le jeton `__app__` suivi de `_app`.
TOKENS = (
    "app",
    "App",
    "APP",
    "appCamel",
    "appKebab",
    "DISPLAY_NAME",
    "ORG",
    "BUNDLE_ID",
    "FLUTTER_VERSION",
    "MELOS_VERSION",
    "REPO_URL",
    "API_PROD",
    "API_STAGING",
    "API_DEV",
    "DATE",
)
TOKEN_RE = re.compile(r"__(%s)__" % "|".join(TOKENS))

# Mots réservés de Java et Kotlin : interdits comme segment d'identifiant
# Android (le package de MainActivity).
JAVA_KEYWORDS = {
    "abstract", "as", "assert", "boolean", "break", "byte", "case", "catch",
    "char", "class", "const", "continue", "default", "do", "double", "else",
    "enum", "extends", "false", "final", "finally", "float", "for", "fun",
    "goto", "if", "implements", "import", "in", "instanceof", "int",
    "interface", "is", "long", "native", "new", "null", "object", "package",
    "private", "protected", "public", "return", "short", "static", "strictfp",
    "super", "switch", "synchronized", "this", "throw", "throws", "transient",
    "true", "try", "typealias", "typeof", "val", "var", "void", "volatile",
    "when", "while",
}

DISPLAY_NAME_RE = re.compile(r"[0-9A-Za-zÀ-ÖØ-öø-ÿŒœ’ .\-]+")
PREFIX_RE = re.compile(r"[a-z][a-z0-9]*(_[a-z0-9]+)*")
BUNDLE_ID_RE = re.compile(r"[a-z][a-z0-9]*(\.[a-z][a-z0-9]*)+")
MAX_DISPLAY_NAME = 30
MAX_PREFIX = 24

IGNORED_FILES = {".DS_Store"}


def fail(message):
    print("ERREUR : " + message, file=sys.stderr)
    sys.exit(1)


def words_of(text):
    """Les mots d'un nom : « Bleom Pay », « BleomPay », « bleom-pay »."""
    ascii_text = (
        unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    )
    return [
        word.lower()
        for word in re.findall(r"[A-Z]+(?![a-z])|[A-Z]?[a-z]+|[0-9]+", ascii_text)
    ]


def cmd_names(args):
    """Écrit les variables shell dérivées du nom de l'app."""
    display = " ".join(args.name.split())
    if not display:
        fail("le nom de l'app est vide.")
    if not DISPLAY_NAME_RE.fullmatch(display):
        fail(
            "« %s » : le nom ne peut contenir que des lettres, des chiffres, "
            "des espaces, des tirets et des points (il entre tel quel dans le "
            "code Dart, le YAML et les fichiers natifs)." % display
        )
    if len(display) > MAX_DISPLAY_NAME:
        fail(
            "« %s » : %d caractères au plus pour le nom (il entre dans des "
            "lignes de code limitées à 80 caractères)."
            % (display, MAX_DISPLAY_NAME)
        )

    if args.prefix:
        prefix = args.prefix
        if not PREFIX_RE.fullmatch(prefix):
            fail(
                "préfixe « %s » invalide : minuscules, chiffres et _ (ex. "
                "bleom_pay), en commençant par une lettre." % prefix
            )
        words = prefix.split("_")
    else:
        words = words_of(display)
        if not words:
            fail("aucun mot utilisable dans « %s » : passez --prefix." % display)
        prefix = "_".join(words)
        if not PREFIX_RE.fullmatch(prefix):
            fail(
                "le préfixe déduit de « %s » (%s) doit commencer par une "
                "lettre : passez --prefix." % (display, prefix)
            )
    if len(prefix) > MAX_PREFIX:
        fail(
            "préfixe « %s » trop long (%d caractères au plus) : passez un "
            "--prefix plus court." % (prefix, MAX_PREFIX)
        )

    values = {
        "DISPLAY_NAME": display,
        "APP_SNAKE": prefix,
        "APP_PASCAL": "".join(word.capitalize() for word in words),
        "APP_CAMEL": words[0] + "".join(w.capitalize() for w in words[1:]),
        "APP_UPPER": prefix.upper(),
        "APP_KEBAB": "-".join(words),
        "APP_COMPACT": "".join(words),
    }
    for key, value in values.items():
        print("%s=%s" % (key, shlex.quote(value)))


def cmd_check_bundle_id(args):
    """Vérifie un identifiant valable à la fois sur iOS et sur Android."""
    bundle_id = args.bundle_id
    if not BUNDLE_ID_RE.fullmatch(bundle_id):
        fail(
            "identifiant « %s » invalide : segments en minuscules et chiffres, "
            "séparés par des points, chacun commençant par une lettre "
            "(ex. com.agiltym.bleompay). Ni tiret (refusé par Android) ni _ "
            "(refusé par iOS)." % bundle_id
        )
    reserved = [s for s in bundle_id.split(".") if s in JAVA_KEYWORDS]
    if reserved:
        fail(
            "identifiant « %s » : « %s » est un mot réservé de Java/Kotlin, "
            "refusé par Android." % (bundle_id, reserved[0])
        )


def substitute(text, values):
    return TOKEN_RE.sub(lambda match: values[match.group(1)], text)


def cmd_render(args):
    """Copie le modèle dans le projet, jetons remplacés (noms et contenus)."""
    values = {}
    for item in args.var:
        key, _, value = item.partition("=")
        values[key] = value
    missing = sorted(set(TOKENS) - set(values))
    if missing:
        fail("valeurs manquantes pour le rendu : " + ", ".join(missing))

    template = os.path.abspath(args.template)
    output = os.path.abspath(args.output)
    count = 0
    for root, dirs, files in os.walk(template):
        dirs.sort()
        for name in sorted(files):
            if name in IGNORED_FILES:
                continue
            source = os.path.join(root, name)
            relative = os.path.relpath(source, template)
            target = os.path.join(output, substitute(relative, values))
            os.makedirs(os.path.dirname(target), exist_ok=True)
            with open(source, "rb") as handle:
                data = handle.read()
            try:
                text = data.decode("utf-8")
            except UnicodeDecodeError:
                with open(target, "wb") as handle:
                    handle.write(data)
            else:
                rendered = substitute(text, values)
                leftover = TOKEN_RE.search(rendered)
                if leftover:
                    fail("jeton %s non remplacé dans %s" % (leftover.group(0), relative))
                with open(target, "w", encoding="utf-8", newline="") as handle:
                    handle.write(rendered)
            shutil.copymode(source, target)
            count += 1
    print("%d fichiers du modèle écrits" % count)


DEPENDENCY_SECTIONS = ("dependencies:", "dev_dependencies:", "dependency_overrides:")
DEPENDENCY_RE = re.compile(r"^  ([A-Za-z0-9_]+):")


def sort_dependencies(text):
    """Trie les sections de dépendances d'un pubspec (lint sort_pub_dependencies).

    Le préfixe choisi change l'ordre alphabétique des packages internes : le
    modèle ne peut pas l'écrire d'avance.
    """
    lines = text.split("\n")
    out = []
    i = 0
    while i < len(lines):
        out.append(lines[i])
        if lines[i].rstrip() not in DEPENDENCY_SECTIONS:
            i += 1
            continue
        i += 1
        entries = []
        pending = []
        while i < len(lines):
            line = lines[i]
            match = DEPENDENCY_RE.match(line)
            if match:
                entries.append((match.group(1), pending + [line]))
                pending = []
            elif line.startswith("    ") and entries:
                entries[-1][1].append(line)
            elif line.startswith("  #"):
                pending.append(line)
            else:
                break
            i += 1
        for _, entry in sorted(entries, key=lambda e: e[0]):
            out.extend(entry)
        out.extend(pending)
    return "\n".join(out)


def cmd_sort_pubspecs(args):
    root = os.path.abspath(args.root)
    for directory, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if not d.startswith(".") and d != "build"]
        if "pubspec.yaml" in files:
            path = os.path.join(directory, "pubspec.yaml")
            text = read(path)
            sorted_text = sort_dependencies(text)
            if sorted_text != text:
                write(path, sorted_text)


def xml_escape(text):
    return (
        text.replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
        .replace('"', "&quot;")
        .replace("'", "&apos;")
    )


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def write(path, text):
    with open(path, "w", encoding="utf-8", newline="") as handle:
        handle.write(text)


def patch_android_manifest(app_dir, display):
    path = os.path.join(app_dir, "android/app/src/main/AndroidManifest.xml")
    text = read(path)
    text, count = re.subn(
        r'android:label="[^"]*"',
        'android:label="%s"' % xml_escape(display),
        text,
        count=1,
    )
    if count != 1:
        fail("android:label introuvable dans " + path)
    if "android.permission.INTERNET" not in text:
        text, count = re.subn(
            r"(<manifest[^>]*>\n)",
            r"\1"
            "    <!-- Appels à l'API. Flutter ne la pose que dans les manifestes"
            " debug\n"
            "         et profile : sans elle, une version release n'a aucun"
            " réseau. -->\n"
            '    <uses-permission android:name="android.permission.INTERNET"'
            " />\n",
            text,
            count=1,
        )
        if count != 1:
            fail("balise <manifest> introuvable dans " + path)
    write(path, text)


def set_plist_string(text, key, value, path):
    pattern = r"(<key>%s</key>\s*<string>)[^<]*(</string>)" % re.escape(key)
    text, count = re.subn(
        pattern, lambda m: m.group(1) + xml_escape(value) + m.group(2), text
    )
    if count != 1:
        fail("clé %s introuvable dans %s" % (key, path))
    return text


def patch_info_plist(app_dir, display, bundle_name):
    path = os.path.join(app_dir, "ios/Runner/Info.plist")
    text = read(path)
    text = set_plist_string(text, "CFBundleDisplayName", display, path)
    text = set_plist_string(text, "CFBundleName", bundle_name, path)
    write(path, text)


# Identifiants fixes des entrées ajoutées au projet Xcode (24 chiffres hexa,
# uniques dans le fichier).
PRIVACY_FILE_REF = "7884E8692EC4D10000A1B2C3"
PRIVACY_BUILD_FILE = "7884E86A2EC4D10000A1B2C3"


def insert_after(text, pattern, line, path, what):
    match = re.search(pattern, text, flags=re.MULTILINE)
    if not match:
        fail("%s introuvable dans %s" % (what, path))
    return text[: match.end()] + line + text[match.end():]


def patch_pbxproj(app_dir):
    """Ajoute ios/Runner/PrivacyInfo.xcprivacy aux ressources de Runner."""
    path = os.path.join(app_dir, "ios/Runner.xcodeproj/project.pbxproj")
    text = read(path)
    if "PrivacyInfo.xcprivacy" in text:
        return
    if PRIVACY_FILE_REF in text or PRIVACY_BUILD_FILE in text:
        fail("identifiants de PrivacyInfo déjà pris dans " + path)
    text = insert_after(
        text,
        r"^/\* Begin PBXBuildFile section \*/\n",
        "\t\t%s /* PrivacyInfo.xcprivacy in Resources */ = {isa = PBXBuildFile;"
        " fileRef = %s /* PrivacyInfo.xcprivacy */; };\n"
        % (PRIVACY_BUILD_FILE, PRIVACY_FILE_REF),
        path,
        "section PBXBuildFile",
    )
    text = insert_after(
        text,
        r"^/\* Begin PBXFileReference section \*/\n",
        "\t\t%s /* PrivacyInfo.xcprivacy */ = {isa = PBXFileReference;"
        " lastKnownFileType = text.xml; path = PrivacyInfo.xcprivacy;"
        ' sourceTree = "<group>"; };\n' % PRIVACY_FILE_REF,
        path,
        "section PBXFileReference",
    )
    text = insert_after(
        text,
        r"^\s*[0-9A-F]{24} /\* Info\.plist \*/,\n",
        "\t\t\t\t%s /* PrivacyInfo.xcprivacy */,\n" % PRIVACY_FILE_REF,
        path,
        "Info.plist du groupe Runner",
    )
    text = insert_after(
        text,
        r"^\s*[0-9A-F]{24} /\* LaunchScreen\.storyboard in Resources \*/,\n",
        "\t\t\t\t%s /* PrivacyInfo.xcprivacy in Resources */,\n"
        % PRIVACY_BUILD_FILE,
        path,
        "ressources de Runner",
    )
    write(path, text)


def cmd_native(args):
    """Nom affiché, permission réseau, manifeste de confidentialité iOS."""
    app_dir = os.path.abspath(args.app_dir)
    patch_android_manifest(app_dir, args.display_name)
    patch_info_plist(app_dir, args.display_name, args.bundle_name)
    patch_pbxproj(app_dir)
    print("Fichiers natifs ajustés")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)

    names = commands.add_parser("names")
    names.add_argument("--name", required=True)
    names.add_argument("--prefix")
    names.set_defaults(func=cmd_names)

    bundle = commands.add_parser("check-bundle-id")
    bundle.add_argument("bundle_id")
    bundle.set_defaults(func=cmd_check_bundle_id)

    render = commands.add_parser("render")
    render.add_argument("--template", required=True)
    render.add_argument("--output", required=True)
    render.add_argument("--var", action="append", default=[])
    render.set_defaults(func=cmd_render)

    pubspecs = commands.add_parser("sort-pubspecs")
    pubspecs.add_argument("--root", required=True)
    pubspecs.set_defaults(func=cmd_sort_pubspecs)

    native = commands.add_parser("native")
    native.add_argument("--app-dir", required=True)
    native.add_argument("--display-name", required=True)
    native.add_argument("--bundle-name", required=True)
    native.set_defaults(func=cmd_native)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
