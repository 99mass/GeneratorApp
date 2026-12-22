import 'dart:io';

import 'package:__app___tooling/__app___tooling.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void _write(String root, String path, String content) {
  File(p.join(root, path))
    ..createSync(recursive: true)
    ..writeAsStringSync(content);
}

void main() {
  late Directory temp;

  setUp(() => temp = Directory.systemTemp.createTempSync('__app___tooling'));
  tearDown(() => temp.deleteSync(recursive: true));

  test('extractDirectives lit imports et exports', () {
    const source = '''
import 'dart:io';
import "package:a/a.dart" show A;
export 'src/x.dart';
// import 'commentaire.dart';
''';
    expect(extractDirectives(source), [
      'dart:io',
      'package:a/a.dart',
      'src/x.dart',
    ]);
  });

  test('loadWorkspace lit les packages et détecte les oubliés', () {
    final root = temp.path;
    _write(root, 'pubspec.yaml', '''
name: ws
workspace:
  - packages/core/__app___core
''');
    _write(root, 'packages/core/__app___core/pubspec.yaml', '''
name: __app___core
publish_to: none
resolution: workspace
dependencies:
  equatable: ^2.0.0
dev_dependencies:
  __app___lints:
    path: ../../__app___lints
''');
    _write(
      root,
      'packages/core/__app___core/analysis_options.yaml',
      'include: package:__app___lints/analysis_options.yaml\n',
    );
    _write(
      root,
      'packages/core/__app___core/lib/a.dart',
      "import 'package:equatable/equatable.dart';\n",
    );
    _write(root, 'packages/core/__app___core/test/a_test.dart', '');
    _write(root, 'packages/core/orphan/pubspec.yaml', 'name: orphan\n');

    final workspace = loadWorkspace(root);
    final core = workspace.byName('__app___core')!;

    expect(core.layer, Layer.core);
    expect(core.dependencies, {'equatable'});
    expect(core.devDependencies, {'__app___lints'});
    expect(core.hasWorkspaceResolution, isTrue);
    expect(core.isPrivate, isTrue);
    expect(core.dartLibFileCount, 1);
    expect(core.testFileCount, 1);
    expect(core.analysisIncludes, [
      'package:__app___lints/analysis_options.yaml',
    ]);
    expect(core.libImports.values.single, ['package:equatable/equatable.dart']);
    expect(workspace.unlistedPackages, ['packages/core/orphan']);
    expect(workspace.byName('inconnu'), isNull);
    expect(runRules(workspace).single.ruleId, 'workspace');
  });
}
