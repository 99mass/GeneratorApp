import 'package:__app___tooling/src/layers.dart';

/// Description d'un package du workspace, lue depuis le disque.
final class PackageInfo {
  /// Crée une description de package.
  const new({
    required this.name,
    required this.relativePath,
    required this.layer,
    this.feature,
    this.dependencies = const {},
    this.devDependencies = const {},
    this.hasWorkspaceResolution = true,
    this.isPrivate = true,
    this.analysisIncludes = const [],
    this.dartLibFileCount = 0,
    this.testFileCount = 0,
    this.libImports = const {},
  });

  /// Nom du package (`name:` du pubspec).
  final String name;

  /// Chemin relatif à la racine, séparateurs `/`.
  final String relativePath;

  /// Couche d'architecture déduite du chemin.
  final Layer layer;

  /// Nom de la feature (uniquement pour domain / data / presentation).
  final String? feature;

  /// Noms des `dependencies` (y compris `flutter` si SDK Flutter).
  final Set<String> dependencies;

  /// Noms des `dev_dependencies`.
  final Set<String> devDependencies;

  /// `resolution: workspace` est présent.
  final bool hasWorkspaceResolution;

  /// `publish_to: none` est présent.
  final bool isPrivate;

  /// Valeur(s) de `include:` dans `analysis_options.yaml`.
  final List<String> analysisIncludes;

  /// Nombre de fichiers `.dart` dans `lib/`.
  final int dartLibFileCount;

  /// Nombre de fichiers `*_test.dart` dans `test/`.
  final int testFileCount;

  /// Imports/exports de chaque fichier de `lib/` (chemin -> URIs).
  final Map<String, List<String>> libImports;

  /// `true` si le package dépend du SDK Flutter.
  bool get usesFlutter => dependencies.contains('flutter');
}

/// Ensemble des packages du monorepo.
final class Workspace {
  /// Crée un workspace.
  const new({required this.packages, this.unlistedPackages = const []});

  /// Packages déclarés dans le `workspace:` du pubspec racine.
  final List<PackageInfo> packages;

  /// Dossiers contenant un pubspec mais absents du `workspace:`.
  final List<String> unlistedPackages;

  /// Retourne le package nommé [name], ou `null` s'il est externe.
  PackageInfo? byName(String name) {
    for (final package in packages) {
      if (package.name == name) return package;
    }
    return null;
  }
}

/// Violation d'une règle.
final class Violation {
  /// Crée une violation.
  const new({
    required this.ruleId,
    required this.package,
    required this.message,
  });

  /// Identifiant de la règle violée.
  final String ruleId;

  /// Package (ou chemin) concerné.
  final String package;

  /// Explication et piste de correction.
  final String message;

  @override
  String toString() => '[$ruleId] $package : $message';
}
