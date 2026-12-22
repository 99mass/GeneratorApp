import 'package:__app___tooling/__app___tooling.dart';
import 'package:test/test.dart';

PackageInfo _package(
  String name,
  String path, {
  Set<String> deps = const {},
  Map<String, List<String>> imports = const {},
  int libFiles = 1,
  int testFiles = 1,
  List<String> includes = const ['package:__app___lints/analysis_options.yaml'],
  Set<String> devDeps = const {'__app___lints'},
}) {
  final info = classifyPath(path);
  return PackageInfo(
    name: name,
    relativePath: path,
    layer: info.layer,
    feature: info.feature,
    dependencies: deps,
    devDependencies: devDeps,
    analysisIncludes: includes,
    dartLibFileCount: libFiles,
    testFileCount: testFiles,
    libImports: imports,
  );
}

final PackageInfo _core = _package('__app___core', 'packages/core/__app___core');
final PackageInfo _network = _package(
  '__app___network',
  'packages/core/__app___network',
  deps: {'__app___core', 'dio'},
);
final PackageInfo _designSystem = _package(
  '__app___design_system',
  'packages/core/__app___design_system',
  deps: {'flutter'},
);
final PackageInfo _authDomain = _package(
  '__app___auth_domain',
  'packages/features/auth/__app___auth_domain',
  deps: {'__app___core'},
);
final PackageInfo _authData = _package(
  '__app___auth_data',
  'packages/features/auth/__app___auth_data',
  deps: {'__app___auth_domain', '__app___core', '__app___network'},
);
final PackageInfo _authPresentation = _package(
  '__app___auth_presentation',
  'packages/features/auth/__app___auth_presentation',
  deps: {
    '__app___auth_domain',
    '__app___design_system',
    'flutter',
    'flutter_riverpod',
  },
);
final PackageInfo _app = _package(
  '__app___app',
  'apps/__app___app',
  deps: {
    '__app___auth_data',
    '__app___auth_presentation',
    'flutter_riverpod',
    'get_it',
  },
  includes: const ['package:__app___lints/analysis_options.app.yaml'],
);

List<PackageInfo> get _valid => [
  _core,
  _network,
  _designSystem,
  _authDomain,
  _authData,
  _authPresentation,
  _app,
];

List<Violation> _check(List<PackageInfo> packages, {List<String>? unlisted}) {
  return runRules(
    Workspace(packages: packages, unlistedPackages: unlisted ?? const []),
  );
}

void main() {
  group('classifyPath', () {
    test('reconnaît chaque couche', () {
      expect(classifyPath('apps/x').layer, Layer.app);
      expect(classifyPath('tools/x').layer, Layer.tooling);
      expect(classifyPath('packages/__app___lints').layer, Layer.tooling);
      expect(classifyPath('packages/core/x').layer, Layer.core);
      final data = classifyPath('packages/features/cart/__app___cart_data');
      expect(data.layer, Layer.data);
      expect(data.feature, 'cart');
      expect(classifyPath('packages/random/x').layer, Layer.unknown);
      expect(
        classifyPath('packages/features/cart/__app___cart_utils').layer,
        Layer.unknown,
      );
    });
  });

  test('un workspace conforme ne produit aucune violation', () {
    expect(_check(_valid), isEmpty);
  });

  group('LayerDependencyRule', () {
    test('domain -> data est interdit', () {
      final violations = _check([
        ..._valid.where((p) => p.name != '__app___auth_domain'),
        _package(
          '__app___auth_domain',
          'packages/features/auth/__app___auth_domain',
          deps: {'__app___core', '__app___auth_data'},
        ),
      ]);
      expect(violations.map((v) => v.ruleId), contains('layers'));
    });

    test('presentation -> data est interdit', () {
      final violations = _check([
        ..._valid.where((p) => p.name != '__app___auth_presentation'),
        _package(
          '__app___auth_presentation',
          'packages/features/auth/__app___auth_presentation',
          deps: {'__app___auth_domain', '__app___auth_data'},
        ),
      ]);
      expect(violations.single.ruleId, 'layers');
      expect(violations.single.message, contains('__app___auth_data'));
    });

    test('domain ou presentation -> base locale est interdit', () {
      final base = _package(
        '__app___local_store',
        'packages/core/__app___local_store',
      );
      for (final (nom, chemin, deps) in [
        (
          '__app___auth_domain',
          'packages/features/auth/__app___auth_domain',
          {'__app___core', '__app___local_store'},
        ),
        (
          '__app___auth_presentation',
          'packages/features/auth/__app___auth_presentation',
          {'__app___auth_domain', '__app___local_store'},
        ),
      ]) {
        final violations = _check([
          ..._valid.where((p) => p.name != nom),
          base,
          _package(nom, chemin, deps: deps),
        ]);
        expect(violations.single.message, contains('base locale'), reason: nom);
      }
    });

    test('data -> base locale est permis', () {
      final violations = _check([
        ..._valid.where((p) => p.name != '__app___auth_data'),
        _package('__app___local_store', 'packages/core/__app___local_store'),
        _package(
          '__app___auth_data',
          'packages/features/auth/__app___auth_data',
          deps: {'__app___auth_domain', '__app___core', '__app___local_store'},
        ),
      ]);
      expect(violations, isEmpty);
    });

    test('presentation -> réseau est interdit', () {
      final violations = _check([
        ..._valid.where((p) => p.name != '__app___auth_presentation'),
        _package(
          '__app___auth_presentation',
          'packages/features/auth/__app___auth_presentation',
          deps: {'__app___auth_domain', '__app___network'},
        ),
      ]);
      expect(violations.single.message, contains('réseau'));
    });

    test('data -> domain d’une autre feature est interdit', () {
      final violations = _check([
        ..._valid,
        _package(
          '__app___cart_domain',
          'packages/features/cart/__app___cart_domain',
        ),
        _package(
          '__app___cart_data',
          'packages/features/cart/__app___cart_data',
          deps: {'__app___cart_domain', '__app___auth_domain'},
        ),
      ]);
      expect(violations.single.package, '__app___cart_data');
    });

    test('data -> interface (design system) est interdit', () {
      final violations = _check([
        ..._valid.where((p) => p.name != '__app___auth_data'),
        _package(
          '__app___auth_data',
          'packages/features/auth/__app___auth_data',
          deps: {'__app___auth_domain', '__app___design_system'},
        ),
      ]);
      expect(violations.single.message, contains('interface'));
    });

    test('un package ne peut pas dépendre d’une app', () {
      final violations = _check([
        ..._valid.where((p) => p.name != '__app___core'),
        _package(
          '__app___core',
          'packages/core/__app___core',
          deps: {'__app___app'},
        ),
      ]);
      expect(violations.single.message, contains('application'));
    });
  });

  group('ExternalDependencyRule', () {
    test('flutter interdit dans domain', () {
      final violations = _check([
        ..._valid.where((p) => p.name != '__app___auth_domain'),
        _package(
          '__app___auth_domain',
          'packages/features/auth/__app___auth_domain',
          deps: {'__app___core', 'flutter'},
        ),
      ]);
      expect(violations.single.ruleId, 'external-deps');
    });

    test('drift et sqlite3 interdits dans domain et presentation', () {
      final violations = _check([
        ..._valid.where(
          (p) => !{
            '__app___auth_domain',
            '__app___auth_presentation',
          }.contains(p.name),
        ),
        _package(
          '__app___auth_domain',
          'packages/features/auth/__app___auth_domain',
          deps: {'__app___core', 'sqlite3'},
        ),
        _package(
          '__app___auth_presentation',
          'packages/features/auth/__app___auth_presentation',
          deps: {'__app___auth_domain', 'drift'},
        ),
      ]);
      expect(violations.map((v) => v.ruleId), [
        'external-deps',
        'external-deps',
      ]);
    });

    test('Riverpod interdit dans core, domain et data', () {
      final violations = _check([
        _package(
          '__app___core',
          'packages/core/__app___core',
          deps: {'riverpod'},
        ),
        _package(
          '__app___auth_domain',
          'packages/features/auth/__app___auth_domain',
          deps: {'__app___core', 'riverpod'},
        ),
        _package(
          '__app___auth_data',
          'packages/features/auth/__app___auth_data',
          deps: {'__app___auth_domain', 'flutter_riverpod'},
        ),
      ]);
      expect(violations.map((v) => v.ruleId), everyElement('external-deps'));
      expect(violations, hasLength(3));
    });

    test('Bloc interdit partout, même en presentation et dans les apps', () {
      final violations = _check([
        _package(
          '__app___auth_presentation',
          'packages/features/auth/__app___auth_presentation',
          deps: {'__app___auth_domain', 'flutter_bloc'},
        ),
        _package('__app___app', 'apps/__app___app', deps: {'bloc'}),
      ]);
      expect(violations.map((v) => v.ruleId), everyElement('external-deps'));
      expect(violations, hasLength(2));
    });
  });

  group('ImportRule', () {
    test('import Flutter interdit dans domain', () {
      final violations = _check([
        ..._valid.where((p) => p.name != '__app___auth_domain'),
        _package(
          '__app___auth_domain',
          'packages/features/auth/__app___auth_domain',
          deps: {'__app___core'},
          imports: {
            'lib/a.dart': ['package:flutter/foundation.dart'],
          },
        ),
      ]);
      expect(violations.single.ruleId, 'imports');
    });

    test('import du src/ d’un autre package interdit', () {
      final violations = _check([
        ..._valid.where((p) => p.name != '__app___auth_data'),
        _package(
          '__app___auth_data',
          'packages/features/auth/__app___auth_data',
          deps: {'__app___auth_domain', '__app___core'},
          imports: {
            'lib/a.dart': [
              'package:__app___auth_data/src/x.dart',
              'package:__app___core/src/result.dart',
            ],
          },
        ),
      ]);
      expect(violations.single.message, contains('__app___core/src'));
    });
  });

  group('Workspace, placement, lints, tests', () {
    test('pubspec non déclaré dans le workspace', () {
      final violations = _check(_valid, unlisted: ['packages/core/orphan']);
      expect(violations.single.ruleId, 'workspace');
    });

    test('resolution et publish_to obligatoires', () {
      const package = PackageInfo(
        name: '__app___x',
        relativePath: 'packages/core/__app___x',
        layer: Layer.core,
        hasWorkspaceResolution: false,
        isPrivate: false,
        analysisIncludes: ['package:__app___lints/analysis_options.yaml'],
        devDependencies: {'__app___lints'},
      );
      final violations = _check([package]);
      expect(violations, hasLength(2));
    });

    test('nommage et emplacement', () {
      final violations = _check([
        _package('auth_core', 'packages/core/auth_core'),
        _package(
          '__app___auth_dom',
          'packages/features/auth/__app___auth_domain',
        ),
        _package('__app___misc', 'packages/misc/__app___misc'),
      ]);
      expect(violations.map((v) => v.ruleId), everyElement('placement'));
      expect(violations, hasLength(3));
    });

    test('une app peut porter un autre nom, sans le préfixe', () {
      final violations = _check([
        ..._valid,
        _package(
          'partenaire_app',
          'apps/partenaire_app',
          includes: const ['package:__app___lints/analysis_options.app.yaml'],
        ),
      ]);
      expect(violations, isEmpty);
    });

    test('une app doit se nommer <nom>_app', () {
      final violations = _check([_package('__app__', 'apps/__app__')]);
      expect(violations.single.ruleId, 'placement');
      expect(violations.single.message, contains('_app'));
    });

    test('lints partagés obligatoires', () {
      final violations = _check([
        _package(
          '__app___core',
          'packages/core/__app___core',
          includes: const ['package:very_good_analysis/x.yaml'],
          devDeps: const {},
        ),
      ]);
      expect(violations.map((v) => v.ruleId), everyElement('lints'));
      expect(violations, hasLength(2));
    });

    test('tests obligatoires si du code existe', () {
      final violations = _check([
        _package('__app___core', 'packages/core/__app___core', testFiles: 0),
        _package(
          '__app___empty',
          'packages/core/__app___empty',
          libFiles: 0,
          testFiles: 0,
        ),
      ]);
      expect(violations.single.package, '__app___core');
    });
  });

  test('Violation.toString est lisible', () {
    const violation = Violation(ruleId: 'r', package: 'p', message: 'm');
    expect(violation.toString(), '[r] p : m');
  });
}
