import 'dart:io';

import 'package:__app___tooling/src/layers.dart';
import 'package:__app___tooling/src/model.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// Dossiers racine scannés pour détecter les packages non déclarés.
const List<String> packageRoots = ['apps', 'packages', 'tools'];

const Set<String> _ignoredDirectories = {
  '.dart_tool',
  'build',
  'android',
  'ios',
  'macos',
  'linux',
  'windows',
  'web',
  'example',
};

final RegExp _directivePattern = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

/// Lit le workspace situé dans [rootPath].
Workspace loadWorkspace(String rootPath) {
  final rootPubspec = _readYamlMap(p.join(rootPath, 'pubspec.yaml'));
  final members = [
    for (final Object? entry in _list(rootPubspec['workspace']))
      p.posix.normalize(entry.toString()),
  ];

  final packages = [
    for (final member in members) _loadPackage(rootPath, member),
  ];
  final listed = members.toSet();
  final unlisted = findPackageDirectories(
    rootPath,
  ).where((dir) => !listed.contains(dir)).toList()..sort();

  return Workspace(packages: packages, unlistedPackages: unlisted);
}

/// Liste (chemins relatifs) les dossiers contenant un `pubspec.yaml`.
List<String> findPackageDirectories(String rootPath) {
  final result = <String>[];
  void visit(Directory directory) {
    if (File(p.join(directory.path, 'pubspec.yaml')).existsSync()) {
      result.add(_relative(directory.path, rootPath));
    }
    for (final child in directory.listSync().whereType<Directory>()) {
      final name = p.basename(child.path);
      if (name.startsWith('.') || _ignoredDirectories.contains(name)) {
        continue;
      }
      visit(child);
    }
  }

  for (final root in packageRoots) {
    final directory = Directory(p.join(rootPath, root));
    if (directory.existsSync()) visit(directory);
  }
  return result;
}

/// Extrait les URIs des directives `import` / `export` d'un source Dart.
List<String> extractDirectives(String source) {
  return [
    for (final match in _directivePattern.allMatches(source)) match.group(1)!,
  ];
}

PackageInfo _loadPackage(String rootPath, String relativePath) {
  final directory = p.join(rootPath, relativePath);
  final pubspec = _readYamlMap(p.join(directory, 'pubspec.yaml'));
  final layerInfo = classifyPath(relativePath);

  final libFiles = _dartFiles(p.join(directory, 'lib'));
  final testFiles = _dartFiles(p.join(directory, 'test'))
      .where((file) => file.endsWith('_test.dart'));

  return PackageInfo(
    name: pubspec['name'].toString(),
    relativePath: relativePath,
    layer: layerInfo.layer,
    feature: layerInfo.feature,
    dependencies: _keys(pubspec['dependencies']),
    devDependencies: _keys(pubspec['dev_dependencies']),
    hasWorkspaceResolution: pubspec['resolution'] == 'workspace',
    isPrivate: pubspec['publish_to'] == 'none',
    analysisIncludes: _analysisIncludes(directory),
    dartLibFileCount: libFiles.length,
    testFileCount: testFiles.length,
    libImports: {
      for (final file in libFiles)
        _relative(file, rootPath): extractDirectives(
          File(file).readAsStringSync(),
        ),
    },
  );
}

List<String> _analysisIncludes(String directory) {
  final file = File(p.join(directory, 'analysis_options.yaml'));
  if (!file.existsSync()) return const [];
  final Object? content = loadYaml(file.readAsStringSync());
  if (content is! Map) return const [];
  final Object? include = content['include'];
  return switch (include) {
    final String value => [value],
    final List<Object?> values => [for (final v in values) v.toString()],
    _ => const [],
  };
}

List<String> _dartFiles(String directoryPath) {
  final directory = Directory(directoryPath);
  if (!directory.existsSync()) return const [];
  return directory
      .listSync(recursive: true)
      .whereType<File>()
      .map((file) => file.path)
      .where((path) => path.endsWith('.dart'))
      .toList()
    ..sort();
}

Map<Object?, Object?> _readYamlMap(String path) {
  final Object? content = loadYaml(File(path).readAsStringSync());
  if (content is! Map) {
    throw FormatException('YAML invalide (objet attendu)', path);
  }
  return Map<Object?, Object?>.from(content);
}

Set<String> _keys(Object? section) {
  if (section is! Map) return const {};
  return {for (final Object? key in section.keys) key.toString()};
}

List<Object?> _list(Object? value) {
  return value is List ? List<Object?>.from(value) : const [];
}

String _relative(String path, String rootPath) {
  return p.relative(path, from: rootPath).replaceAll(r'\', '/');
}
