## Contexte

<!-- Pourquoi cette PR ? Lien vers le ticket. -->

## Changements

<!-- Ce qui change, package par package. -->

## Comment tester

<!-- Étapes pour le reviewer. Captures d'écran si UI. -->

## Checklist

- [ ] Le titre de la PR suit Conventional Commits (`feat(auth): …`)
- [ ] `melos run ci` passe en local
- [ ] Les règles de dépendance entre couches sont respectées (aucune exception ajoutée)
- [ ] Tests ajoutés / mis à jour (cas nominal + cas d'erreur)
- [ ] Pas de logique métier dans les widgets ni dans l'app
- [ ] Pas de `get_it` hors de `apps/`
- [ ] Documentation mise à jour si l'architecture ou une API publique change
