import 'package:__app___tooling/src/layers.dart';
import 'package:__app___tooling/src/model.dart';

/// Règle d'architecture vérifiée sur tout le workspace.
abstract interface class ArchitectureRule {
  /// Identifiant court, affiché dans les violations.
  String get id;

  /// Retourne toutes les violations trouvées.
  Iterable<Violation> check(Workspace workspace);
}

/// Règles appliquées par `melos run check:architecture`.
const List<ArchitectureRule> defaultRules = [
  WorkspaceMembershipRule(),
  PackagePlacementRule(),
  LayerDependencyRule(),
  ExternalDependencyRule(),
  ImportRule(),
  SharedLintsRule(),
  TestsRequiredRule(),
];

/// Exécute [rules] et renvoie les violations triées.
List<Violation> runRules(
  Workspace workspace, [
  List<ArchitectureRule> rules = defaultRules,
]) {
  return [for (final rule in rules) ...rule.check(workspace)]
    ..sort((a, b) => a.toString().compareTo(b.toString()));
}

/// Tout package doit être déclaré dans le workspace et rester privé.
final class WorkspaceMembershipRule implements ArchitectureRule {
  /// Crée la règle.
  const new();

  @override
  String get id => 'workspace';

  @override
  Iterable<Violation> check(Workspace workspace) sync* {
    for (final path in workspace.unlistedPackages) {
      yield Violation(
        ruleId: id,
        package: path,
        message:
            'pubspec trouvé mais absent de `workspace:` '
            'dans le pubspec racine.',
      );
    }
    for (final package in workspace.packages) {
      if (!package.hasWorkspaceResolution) {
        yield Violation(
          ruleId: id,
          package: package.name,
          message: 'ajouter `resolution: workspace` dans le pubspec.',
        );
      }
      if (!package.isPrivate) {
        yield Violation(
          ruleId: id,
          package: package.name,
          message: 'ajouter `publish_to: none` dans le pubspec.',
        );
      }
    }
  }
}

/// Les packages sont rangés et nommés selon leur couche.
final class PackagePlacementRule implements ArchitectureRule {
  /// Crée la règle.
  const new();

  @override
  String get id => 'placement';

  @override
  Iterable<Violation> check(Workspace workspace) sync* {
    for (final package in workspace.packages) {
      if (package.layer == Layer.unknown) {
        yield Violation(
          ruleId: id,
          package: package.name,
          message:
              'emplacement non reconnu (${package.relativePath}). '
              'Attendu : apps/<app>, packages/core/<pkg> ou '
              'packages/features/<feature>/__app___<feature>_<couche>.',
        );
        continue;
      }
      if (package.layer == Layer.app) {
        // Une app porte sa propre marque : le préfixe
        // `__app___` est réservé au code partagé.
        if (!package.name.endsWith('_app')) {
          yield Violation(
            ruleId: id,
            package: package.name,
            message: 'une app doit se nommer `<nom>_app`.',
          );
        }
      } else if (!package.name.startsWith('__app___')) {
        yield Violation(
          ruleId: id,
          package: package.name,
          message: 'le nom doit commencer par `__app___`.',
        );
      }
      final feature = package.feature;
      if (feature != null) {
        final expected = '__app___${feature}_${package.layer.name}';
        if (package.name != expected) {
          yield Violation(
            ruleId: id,
            package: package.name,
            message: 'nom attendu : `$expected`.',
          );
        }
      }
    }
  }
}

/// Sens des dépendances entre packages internes (Clean Architecture).
final class LayerDependencyRule implements ArchitectureRule {
  /// Crée la règle.
  ///
  /// [uiCorePackages] : packages core purement UI (interdits en data).
  /// [dataCorePackages] : packages core d'accès aux données, réseau ou base
  /// locale (interdits en domain et en presentation).
  const new({
    this.uiCorePackages = const {'__app___design_system'},
    this.dataCorePackages = const {'__app___network', '__app___local_store'},
  });

  /// Packages core réservés à l'UI.
  final Set<String> uiCorePackages;

  /// Packages core réservés à la couche data : le réseau, la base locale.
  final Set<String> dataCorePackages;

  @override
  String get id => 'layers';

  @override
  Iterable<Violation> check(Workspace workspace) sync* {
    for (final package in workspace.packages) {
      for (final dependencyName in package.dependencies) {
        final dependency = workspace.byName(dependencyName);
        if (dependency == null) continue;
        final reason = forbiddenReason(package, dependency);
        if (reason != null) {
          yield Violation(
            ruleId: id,
            package: package.name,
            message: '-> $dependencyName interdit : $reason',
          );
        }
      }
    }
  }

  /// Raison pour laquelle [from] ne peut pas dépendre de [to], ou `null`.
  String? forbiddenReason(PackageInfo from, PackageInfo to) {
    if (to.layer == Layer.app) {
      return 'aucun package ne dépend d’une application.';
    }
    if (to.layer == Layer.tooling) {
      return 'outillage : uniquement en dev_dependencies.';
    }
    final sameFeature = from.feature == to.feature;
    return switch ((from.layer, to.layer)) {
      (Layer.app || Layer.tooling || Layer.unknown, _) => null,
      (Layer.core, Layer.core) => null,
      (Layer.core, _) => 'core ne dépend que de core.',
      (Layer.domain, Layer.domain) => null,
      (Layer.domain, Layer.core) when dataCorePackages.contains(to.name) =>
        'domain ne parle ni au réseau ni à la base locale : passer par un '
            'repository.',
      (Layer.domain, Layer.core) when !to.usesFlutter => null,
      (Layer.domain, _) =>
        'domain ne dépend que de core pur Dart ou d’autres domain.',
      (Layer.data, Layer.domain) when sameFeature => null,
      (Layer.data, Layer.domain) =>
        'data n’utilise que le domain de sa propre feature.',
      (Layer.data, Layer.core) when !uiCorePackages.contains(to.name) => null,
      (Layer.data, Layer.core) =>
        'data ne dépend pas de l’interface (design system).',
      (Layer.data, _) =>
        'data ne dépend ni de presentation ni d’une autre data.',
      (Layer.presentation, Layer.domain) => null,
      (Layer.presentation, Layer.core)
          when !dataCorePackages.contains(to.name) =>
        null,
      (Layer.presentation, Layer.core) =>
        'presentation ne parle ni au réseau ni à la base locale : passer par '
            'le domain.',
      (Layer.presentation, Layer.data) =>
        'presentation ne dépend jamais de data : passer par le domain.',
      (Layer.presentation, Layer.presentation) when sameFeature => null,
      (Layer.presentation, _) =>
        'pas de dépendance entre features ; naviguer via callbacks.',
    };
  }
}

/// Dépendances externes interdites par couche.
final class ExternalDependencyRule implements ArchitectureRule {
  /// Crée la règle.
  const new({this.forbidden = ExternalDependencyRule.defaultForbidden});

  /// Bloc est écarté : Riverpod est l'unique gestionnaire d'état du monorepo.
  static const Set<String> _bloc = {'bloc', 'flutter_bloc'};

  /// Riverpod reste confiné à la presentation et aux apps.
  static const Set<String> _riverpod = {
    'riverpod',
    'flutter_riverpod',
    'hooks_riverpod',
  };

  /// La base locale (SQLite, drift) reste dans la couche data et dans
  /// `__app___local_store`, s'il est créé.
  static const Set<String> _baseLocale = {'drift', 'sqlite3'};

  /// Interdictions par défaut.
  static const Map<Layer, Set<String>> defaultForbidden = {
    Layer.app: _bloc,
    Layer.core: {'get_it', 'go_router', ..._bloc, ..._riverpod},
    Layer.domain: {
      'flutter',
      'dio',
      'http',
      'get_it',
      'go_router',
      'shared_preferences',
      ..._baseLocale,
      ..._bloc,
      ..._riverpod,
    },
    Layer.data: {'go_router', 'get_it', 'material_ui', ..._bloc, ..._riverpod},
    Layer.presentation: {
      'dio',
      'http',
      'get_it',
      'go_router',
      ..._baseLocale,
      ..._bloc,
    },
  };

  /// Interdictions appliquées.
  final Map<Layer, Set<String>> forbidden;

  @override
  String get id => 'external-deps';

  @override
  Iterable<Violation> check(Workspace workspace) sync* {
    for (final package in workspace.packages) {
      final banned = forbidden[package.layer] ?? const <String>{};
      for (final dependency in package.dependencies.intersection(banned)) {
        yield Violation(
          ruleId: id,
          package: package.name,
          message:
              '`$dependency` est interdit dans la couche '
              '${package.layer.name}.',
        );
      }
    }
  }
}

/// Imports interdits dans le code de `lib/`.
final class ImportRule implements ArchitectureRule {
  /// Crée la règle.
  const new();

  static const Map<Layer, List<String>> _forbiddenPrefixes = {
    Layer.domain: [
      'package:flutter/',
      'package:material_ui/',
      'package:cupertino_ui/',
      'dart:ui',
      'dart:io',
      'dart:html',
    ],
    Layer.data: ['package:material_ui/', 'package:cupertino_ui/'],
    Layer.presentation: ['package:dio/', 'package:http/'],
  };

  @override
  String get id => 'imports';

  @override
  Iterable<Violation> check(Workspace workspace) sync* {
    for (final package in workspace.packages) {
      final prefixes = _forbiddenPrefixes[package.layer] ?? const <String>[];
      final entries = package.libImports.entries;
      for (final MapEntry(key: file, value: uris) in entries) {
        for (final uri in uris) {
          if (prefixes.any(uri.startsWith)) {
            yield Violation(
              ruleId: id,
              package: package.name,
              message:
                  '$file importe `$uri`, interdit en '
                  '${package.layer.name}.',
            );
          }
          if (_isPrivateImportOfOtherPackage(uri, package.name)) {
            yield Violation(
              ruleId: id,
              package: package.name,
              message:
                  '$file importe `$uri` : n’importer que l’API '
                  'publique (pas de `src/`).',
            );
          }
        }
      }
    }
  }

  bool _isPrivateImportOfOtherPackage(String uri, String ownName) {
    final match = RegExp('^package:([a-z0-9_]+)/src/').firstMatch(uri);
    return match != null && match.group(1) != ownName;
  }
}

/// Tous les packages utilisent les règles de lint partagées.
final class SharedLintsRule implements ArchitectureRule {
  /// Crée la règle.
  const new();

  @override
  String get id => 'lints';

  @override
  Iterable<Violation> check(Workspace workspace) sync* {
    for (final package in workspace.packages) {
      if (package.name == '__app___lints') continue;
      final usesSharedLints = package.analysisIncludes.any(
        (include) => include.startsWith('package:__app___lints/'),
      );
      if (!usesSharedLints) {
        yield Violation(
          ruleId: id,
          package: package.name,
          message:
              'analysis_options.yaml doit inclure '
              '`package:__app___lints/...`.',
        );
      }
      if (!package.devDependencies.contains('__app___lints')) {
        yield Violation(
          ruleId: id,
          package: package.name,
          message: 'ajouter `__app___lints` en dev_dependencies.',
        );
      }
    }
  }
}

/// Tout package contenant du code doit avoir des tests.
final class TestsRequiredRule implements ArchitectureRule {
  /// Crée la règle.
  const new();

  @override
  String get id => 'tests';

  @override
  Iterable<Violation> check(Workspace workspace) sync* {
    for (final package in workspace.packages) {
      if (package.dartLibFileCount > 0 && package.testFileCount == 0) {
        yield Violation(
          ruleId: id,
          package: package.name,
          message: 'aucun fichier *_test.dart dans test/.',
        );
      }
    }
  }
}
