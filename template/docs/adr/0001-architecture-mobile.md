# ADR 0001 · Architecture de l'app __DISPLAY_NAME__

- **Statut :** accepté (socle généré à la création du dépôt).
- **Date :** __DATE__.
- **Portée :** l'app `apps/__app___app` et les packages de `packages/`.

## Contexte

L'app démarre d'un socle commun aux projets mobiles de l'équipe : monorepo
Melos, Clean Architecture en packages, règles d'architecture vérifiées en CI
(voir [ARCHITECTURE.md](../ARCHITECTURE.md)). Cet ADR fixe ce que le socle
décide déjà, et liste ce qui reste à décider pour ce produit.

## Décisions

### 1. Une app, des features en packages

- Une seule app, `apps/__app___app`. Elle ne fait que composer :
  configuration, injection, navigation.
- Le code métier vit dans des packages **par domaine** :
  `packages/features/<domaine>/__app___<domaine>_{domain,data,presentation}`.
  La feature `auth` sert de modèle.

### 2. Configuration

Par un fichier `.env` (`APP_ENV` : `dev`, `staging`, `prod` ;
`API_BASE_URL`), copie de `apps/__app___app/.env.example`, embarqué dans
l'app et validé au démarrage par `AppConfig`. **Aucun secret** dans le dépôt
ni dans le binaire. Voir le [README](../../README.md#3-lancer-lapplication).

### 3. État et navigation

- **Riverpod 3** (`flutter_riverpod`, sans génération de code).
- **go_router** : redirections centralisées selon l'état de la session
  (`redirectFor` dans `app_router.dart`).

### 4. Réseau

- **Dio**, enveloppé par `ApiClient` (`__app___network`) : chaque appel
  renvoie un `Result<T>`, les erreurs HTTP sont converties en `Failure`
  (`mapDioException`). Le `User-Agent` porte le nom et la version de l'app.

### 5. Erreurs non attrapées

`poserJournalDesErreurs` (`main.dart`) journalise le type et la pile, jamais
le message. Aucun outil de remontée des plantages n'est branché.

## À décider

| Sujet | Question |
|---|---|
| Session | Jetons (bearer + refresh) ou cookies ? Où les stocker (`SecureStore`, implémentation à brancher) ? |
| Stockage local | Faut-il un cache ou une base locale ? Chiffrée ? |
| Remontée des plantages | Quel outil (Sentry, Crashlytics…) ? Quelles données retirer avant l'envoi ? |
| Langues | Une seule langue (français) ou ARB dès le départ ? |
| Notifications push | Nécessaires ? Si oui : capability Push iOS, profils, Firebase. |

Chaque décision prise ici s'ajoute en section « Décisions », ou dans un
nouvel ADR (`docs/adr/0002-….md`) si elle est longue.
