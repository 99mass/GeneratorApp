import 'dart:io';

import 'package:args/args.dart';
import 'package:__app___tooling/__app___tooling.dart';
import 'package:path/path.dart' as p;

/// Échoue si un package passe sous le seuil de couverture.
///
/// Usage :
/// `dart run __app___tooling:coverage_gate --min=80 \`
/// `--exclude=__app___app`
///
/// Avec `--only=a,b`, seuls ces packages sont contrôlés : sur une branche de
/// feature, ceux dont les tests ont tourné (`tools/ci/tester_touches.sh`).
void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('root', defaultsTo: '.', help: 'Racine du monorepo.')
    ..addOption('min', defaultsTo: '80', help: 'Seuil minimal en %.')
    ..addMultiOption('exclude', help: 'Packages exclus du contrôle.')
    ..addMultiOption(
      'only',
      help: 'Ne contrôler que ces packages (ceux testés sur une branche).',
    )
    ..addFlag('help', abbr: 'h', negatable: false);
  final args = parser.parse(arguments);
  if (args.flag('help')) {
    stdout.writeln(parser.usage);
    return;
  }

  final root = args.option('root')!;
  final minimum = double.parse(args.option('min')!);
  final excluded = args.multiOption('exclude').toSet();
  final only = args.wasParsed('only')
      ? {
          for (final name in args.multiOption('only'))
            if (name.trim().isNotEmpty) name.trim(),
        }
      : null;
  final workspace = loadWorkspace(root);

  var failed = false;
  var total = CoverageSummary.empty;
  stdout.writeln('Couverture (seuil : ${minimum.toStringAsFixed(0)} %)');

  for (final package in workspace.packages) {
    if (!checksCoverage(
      package.name,
      testFileCount: package.testFileCount,
      excluded: excluded,
      only: only,
    )) {
      continue;
    }
    final report = File(
      p.join(root, package.relativePath, 'coverage', 'lcov.info'),
    );
    if (!report.existsSync()) {
      stderr.writeln('  ❌ ${package.name} : coverage/lcov.info absent');
      failed = true;
      continue;
    }
    final summary = parseLcov(report.readAsStringSync());
    total += summary;
    final ok = summary.percent >= minimum;
    failed = failed || !ok;
    final percent = summary.percent.toStringAsFixed(1).padLeft(5);
    stdout.writeln('  ${ok ? '✅' : '❌'} $percent %  ${package.name}');
  }

  stdout.writeln('  Total : ${total.percent.toStringAsFixed(1)} %');
  if (failed) {
    stderr.writeln('Seuil de couverture non atteint.');
    exitCode = 1;
  }
}
