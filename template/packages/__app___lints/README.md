# __app___lints

Règles d'analyse statique partagées.

- Packages : `include: package:__app___lints/analysis_options.yaml`
- Apps : `include: package:__app___lints/analysis_options.app.yaml`

Ajouter `__app___lints` en `dev_dependencies` (path) de chaque package.
Le check d'architecture refuse tout package qui n'utilise pas ces règles.
