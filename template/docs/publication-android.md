# Publier l'app Android sur le Play Store (Codemagic)

Le workflow `android-play` de [`codemagic.yaml`](../codemagic.yaml)
construit l'AAB, le signe avec la clé d'upload et l'envoie sur la piste
**interne** du Play Store, en brouillon.

On le lance à la main. Un push ne le déclenche pas. Pour construire à la main,
voir le [README de l'app](../apps/__app___app/README.md#publier-sur-le-play-store-android).

| | |
|---|---|
| Package | `__BUNDLE_ID__` (le même que sur iOS) |
| Machine | Mac mini M2, Java 17, Flutter de `.fvmrc` |
| Signature | Clé d'upload importée dans Codemagic ; Google re-signe l'app (Play App Signing) |
| Piste | Interne, envoyée en brouillon |

## 1. Mise en place (une seule fois)

### Créer la clé d'upload

Voir le [README de l'app](../apps/__app___app/README.md#1-créer-la-clé-dupload-une-seule-fois).
Rangez le keystore et son mot de passe dans le coffre de l'équipe.

### Créer l'app dans la Play Console

1. **Toutes les applications > Créer une application** : nom, langue par
   défaut (français), application, gratuite ou payante.
2. **Le premier AAB s'envoie à la main** : l'API de Google ne publie que
   sur une app qui a déjà un binaire. Construisez-le en local (README de
   l'app), puis **Tests > Tests internes > Créer une release**, et
   déposez l'AAB. Acceptez Play App Signing quand la console le propose.
3. Dans **Tests internes > Testeurs**, créer une liste et y ajouter les
   testeurs.

### Donner l'accès à Codemagic

1. Dans Google Cloud, créer un **compte de service** et une clé JSON (le
   projet lié à la Play Console, ou un projet dédié), puis activer l'API
   **Google Play Android Developer**.
2. Dans la Play Console : **Utilisateurs et autorisations > Inviter**,
   l'e-mail du compte de service, avec les droits de release sur l'app.
3. Dans Codemagic :
   - **Team settings > Code signing identities > Android keystores** :
     importer le keystore d'upload sous la référence
     `__appKebab__-upload`, avec son mot de passe, l'alias (`upload`) et le
     mot de passe de la clé ;
   - **Environment variables** de l'app, groupe `google-play` :
     `GCLOUD_SERVICE_ACCOUNT_CREDENTIALS`, le contenu du JSON, marqué
     **Secret**.

## 2. Lancer un build

**Start new build**, choisir la branche et le workflow
« __DISPLAY_NAME__ - Android Play (piste interne) ». Codemagic demande l'API
visée (`prod`, `staging`, `dev`), comme pour iOS : voir
[publication-ios.md](publication-ios.md#2-lancer-un-build).

### Version et numéro de build

- La version vient de `apps/__app___app/pubspec.yaml`.
- Le numéro de build (`versionCode`) est calculé : le plus haut de la Play
  Console, toutes pistes confondues, plus un. Le `+N` du pubspec n'est pas
  utilisé.

## 3. Ce que fait le workflow

| Étape | Rôle |
|---|---|
| Vérifications | Accès Play et keystore présents, version et numéro de build |
| Flutter aligné | Le Flutter de Codemagic est celui de `.fvmrc` |
| Configuration de l'app | Écrit `apps/__app___app/.env` pour l'API choisie |
| Signature | Écrit `android/key.properties` depuis le keystore de Codemagic |
| AAB signée | `flutter build appbundle --release -P __appCamel__StoreRelease=true --obfuscate` |
| Contrôle de l'AAB | Refuse un AAB signé avec la clé debug |
| Envoi | Piste interne, en brouillon : la release se confirme dans la Play Console |

Artefacts gardés : l'AAB, les symboles Dart
(`__appKebab__-symboles-dart-<version>-<build>.zip`) et `mapping.txt`.
**Archivez-les pour chaque build envoyée, hors du dépôt.**

Une fois le parcours rodé, passez `submit_as_draft` à `false` dans
`codemagic.yaml` pour publier directement sur la piste interne.

## 4. Erreurs fréquentes

| Message | Que faire |
|---|---|
| `absentes (groupe 'google-play' ou keystore '__appKebab__-upload')` | Importer le keystore et créer le groupe (section 1) |
| `dernier numéro de build '…' illisible` | Le premier AAB n'a pas été envoyé à la main, ou le compte de service n'a pas accès à l'app |
| `AAB signée avec la clé debug` | `key.properties` n'a pas été lu : vérifier l'étape « Signature » |
| `Version code … has already been used` | Un AAB a été envoyé hors Codemagic avec un numéro plus haut : relancer, le calcul le reprend |
| `Flutter …, .fvmrc demande …` | Aligner `flutter:` de `codemagic.yaml` sur `.fvmrc` |
