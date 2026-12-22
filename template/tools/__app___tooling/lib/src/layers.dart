/// Couches d'architecture du monorepo.
enum Layer {
  /// `apps/*` : composition root (DI, routing, flavors).
  app,

  /// `packages/core/*` : briques transverses sans logique métier.
  core,

  /// `packages/features/<f>/*_domain` : entités, contrats, cas d'usage.
  domain,

  /// `packages/features/<f>/*_data` : DTO, data sources, repositories.
  data,

  /// `packages/features/<f>/*_presentation` : état + UI.
  presentation,

  /// `packages/__app___lints`, `tools/*` : outillage de dev.
  tooling,

  /// Emplacement non reconnu.
  unknown,
}

/// Résultat de [classifyPath].
typedef LayerInfo = ({Layer layer, String? feature});

/// Déduit la couche (et la feature) d'un package depuis son chemin relatif.
LayerInfo classifyPath(String relativePath) {
  final segments = relativePath
      .replaceAll(r'\', '/')
      .split('/')
      .where((s) => s.isNotEmpty && s != '.')
      .toList();

  return switch (segments) {
    ['apps', _] => (layer: Layer.app, feature: null),
    ['tools', _] => (layer: Layer.tooling, feature: null),
    ['packages', '__app___lints'] => (layer: Layer.tooling, feature: null),
    ['packages', 'core', _] => (layer: Layer.core, feature: null),
    ['packages', 'features', final feature, final name] => (
      layer: _featureLayer(name),
      feature: feature,
    ),
    _ => (layer: Layer.unknown, feature: null),
  };
}

Layer _featureLayer(String packageName) {
  if (packageName.endsWith('_domain')) return Layer.domain;
  if (packageName.endsWith('_data')) return Layer.data;
  if (packageName.endsWith('_presentation')) return Layer.presentation;
  return Layer.unknown;
}
