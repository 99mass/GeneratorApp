# Publier l'app iOS sur TestFlight (Codemagic)

Le workflow `ios-testflight` de [`codemagic.yaml`](../codemagic.yaml)
construit l'app iOS, la signe pour l'App Store et l'envoie dans App Store
Connect. Les testeurs internes la reçoivent dans TestFlight quand Apple a fini
de la traiter.

On le lance à la main. Un push ne le déclenche pas.

| | |
|---|---|
| Bundle ID | `__BUNDLE_ID__` (le même que sur Android) |
| Machine | Mac mini M2, dernier Xcode de Codemagic, Flutter de `.fvmrc` |
| Signature | Certificat de distribution et profil App Store, récupérés ou créés à chaque build |
| Notifications push | Non configurées (voir §6) |

## 1. Mise en place (une seule fois)

### Créer l'app dans App Store Connect

L'API d'Apple ne crée pas d'app : il faut la créer à la main.

1. Le bundle ID doit être enregistré dans l'équipe Apple. Deux façons de le
   faire :
   - lancer le workflow une première fois : il enregistre `__BUNDLE_ID__`,
     puis s'arrête en disant que l'app manque ;
   - ou, dans le portail développeur : **Certificates, Identifiers & Profiles
     > Identifiers > +**, App ID explicite `__BUNDLE_ID__`.
2. Dans App Store Connect : **Apps > + > Nouvelle app**.
   - Plateforme : iOS.
   - Nom : le nom affiché sur l'App Store. Il doit être libre sur tout le
     store.
   - Langue principale : français.
   - Bundle ID : `__BUNDLE_ID__`.
   - SKU : un code interne, par exemple `__appKebab__-ios`.
3. Dans **TestFlight > Tests internes**, créer un groupe avec la
   distribution automatique, puis y ajouter les testeurs. Un testeur interne
   doit être membre de l'équipe App Store Connect.

### Brancher le dépôt dans Codemagic

1. **Add application > GitHub**, choisir le dépôt, puis la configuration par
   `codemagic.yaml`. Codemagic lit ce fichier à la racine de la branche
   lancée.
2. Dans l'app Codemagic : **Environment variables**, groupe
   `ios-credentials`, chaque variable marquée **Secret** :

| Variable | Contenu |
|---|---|
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID de la clé d'API App Store Connect |
| `APP_STORE_CONNECT_KEY_IDENTIFIER` | Key ID de cette clé |
| `APP_STORE_CONNECT_PRIVATE_KEY` | Contenu du fichier `AuthKey_<KeyID>.p8` |
| `CERTIFICATE_PRIVATE_KEY` | Clé privée RSA du certificat de distribution |

Si l'équipe Apple sert déjà à une autre app, reprenez les mêmes valeurs : le
même certificat de distribution sert à toutes les apps de l'équipe (Apple en
limite le nombre). Pour ne les tenir qu'à un endroit, faites-en un groupe
d'équipe Codemagic. Ne les copiez jamais dans le dépôt ni dans une
messagerie.

## 2. Lancer un build

**Start new build**, choisir la branche et le workflow
« __DISPLAY_NAME__ - iOS TestFlight ». Codemagic demande l'API visée :

| `api` | `APP_ENV` | `API_BASE_URL` |
|---|---|---|
| `prod` (par défaut) | `prod` | `__API_PROD__` |
| `staging` | `staging` | `__API_STAGING__` |
| `dev` | `dev` | `__API_DEV__` |

Le `.env` embarqué est écrit à partir de `.env.example`, avec cette API. Le
build porte l'étiquette `API <choix>` dans Codemagic. TestFlight, lui, ne
montre pas l'API : notez-la dans « À tester » si vous envoyez une build qui ne
vise pas la prod.

Les URL d'API se changent dans `codemagic.yaml` (`definitions` >
`configuration`), dans le README et dans ce document.

### Version et numéro de build

- La version vient de `apps/__app___app/pubspec.yaml` (`0.1.0` pour
  `version: 0.1.0+1`).
- Le numéro de build est calculé : le plus haut dans App Store Connect, toutes
  versions confondues, plus un. Le `+N` du pubspec n'est pas utilisé.
- Après la sortie d'une version sur l'App Store, Apple refuse de nouvelles
  builds de cette version : montez la `version` du pubspec (et
  `versionPubspec` dans `lib/src/config/version_app.dart`).

## 3. Ce que fait le workflow

| Étape | Rôle |
|---|---|
| Vérifications | Variables présentes, bundle ID enregistré, app présente dans App Store Connect, version et numéro de build |
| Flutter aligné | Le Flutter de Codemagic est celui de `.fvmrc` |
| Configuration de l'app | Écrit `apps/__app___app/.env` pour l'API choisie |
| Signature | Récupère ou crée le certificat et le profil App Store, et les applique au projet Xcode |
| Dépendances | `flutter pub get` à la racine (workspace) |
| IPA signée | `flutter build ipa --release --obfuscate`, comme la release décrite dans le README de l'app |
| Contrôle de l'IPA | Bundle ID, version, build, signature de distribution, manifeste de confidentialité, `.env` embarqué |
| Envoi | Vers App Store Connect, sans Beta App Review (testeurs internes) |

Artefacts gardés par Codemagic : l'IPA, les symboles Dart
(`__appKebab__-symboles-dart-<version>-<build>.zip`) et les dSYM. **Archivez
les symboles et les dSYM de chaque build envoyée, hors du dépôt** : sans eux,
les traces d'erreur de cette build ne se relisent plus (`flutter symbolize`).

## 4. Après l'envoi

1. Apple traite la build, en 10 à 30 minutes. Un e-mail arrive quand elle
   est prête, ou quand elle est refusée.
2. **Conformité à l'export** : tant qu'elle n'est pas déclarée, TestFlight
   affiche « Conformité manquante » et les testeurs ne peuvent pas installer
   la build. Il faut répondre dans App Store Connect, pour chaque build. Si
   l'app n'utilise que le chiffrement standard d'iOS (HTTPS), ajoutez
   `ITSAppUsesNonExemptEncryption` à `false` dans `Info.plist` pour ne plus
   avoir la question.
3. Les étiquettes de confidentialité (« App Privacy ») de la fiche App Store
   se remplissent dans App Store Connect avant la première soumission à
   l'App Store. TestFlight ne les demande pas.

## 5. Erreurs fréquentes

| Message | Que faire |
|---|---|
| `absentes du groupe 'ios-credentials'` | Créer le groupe dans l'app Codemagic (section 1) |
| `aucune app __BUNDLE_ID__ dans App Store Connect` | Créer l'app (section 1), puis relancer |
| `Flutter …, .fvmrc demande …` | Aligner `flutter:` de `codemagic.yaml` sur `.fvmrc` |
| `ITMS-90186` ou `ITMS-90062` à l'envoi | La version est close : monter la `version` du pubspec |
| `ITMS-91053: Missing API declaration` (e-mail d'Apple) | Un code natif utilise une API dont la raison manque : l'ajouter dans `apps/__app___app/ios/Runner/PrivacyInfo.xcprivacy` |

## 6. Le jour où l'app reçoit des notifications push

- activer la capability Push Notifications sur l'App ID `__BUNDLE_ID__`, et
  `aps-environment` dans `Runner/Runner.entitlements` ;
- supprimer les profils App Store créés sans push, pour en générer un
  nouveau ;
- importer une clé APNs de l'équipe qui signe l'app dans le service d'envoi
  (Firebase, par exemple).
