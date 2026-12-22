import 'dart:io';

import 'package:args/args.dart';
import 'package:__app___tooling/__app___tooling.dart';

/// Vérifie les règles d'architecture du monorepo.
///
/// Usage :
/// `dart run __app___tooling:architecture_check [--root .]`
void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('root', defaultsTo: '.', help: 'Racine du monorepo.')
    ..addFlag('help', abbr: 'h', negatable: false);
  final args = parser.parse(arguments);
  if (args.flag('help')) {
    stdout.writeln(parser.usage);
    return;
  }

  final workspace = loadWorkspace(args.option('root')!);
  final violations = runRules(workspace);
  final count = workspace.packages.length;

  if (violations.isEmpty) {
    stdout.writeln('✅ Architecture conforme ($count packages analysés).');
    return;
  }
  stderr.writeln('❌ ${violations.length} violation(s) d’architecture :');
  for (final violation in violations) {
    stderr.writeln('  • $violation');
  }
  stderr.writeln('\nVoir docs/ARCHITECTURE.md pour les règles.');
  exitCode = 1;
}
