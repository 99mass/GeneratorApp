import 'dart:convert';

/// Couverture de lignes agrégée.
final class CoverageSummary {
  /// Crée un résumé.
  const new({required this.linesFound, required this.linesHit});

  /// Résumé vide.
  static const CoverageSummary empty = CoverageSummary(
    linesFound: 0,
    linesHit: 0,
  );

  /// Lignes exécutables trouvées.
  final int linesFound;

  /// Lignes exécutées par les tests.
  final int linesHit;

  /// Pourcentage de couverture (100 si aucune ligne).
  double get percent => linesFound == 0 ? 100 : linesHit * 100 / linesFound;

  /// Additionne deux résumés.
  CoverageSummary operator +(CoverageSummary other) {
    return CoverageSummary(
      linesFound: linesFound + other.linesFound,
      linesHit: linesHit + other.linesHit,
    );
  }
}

/// `true` si le seuil contrôle la couverture du package [name] : il a des
/// tests ([testFileCount]) et n'est pas dans [excluded]. Avec [only], ceux-là
/// seulement : sur une branche de feature, les packages testés.
bool checksCoverage(
  String name, {
  required int testFileCount,
  Set<String> excluded = const {},
  Set<String>? only,
}) =>
    testFileCount > 0 &&
    !excluded.contains(name) &&
    (only == null || only.contains(name));

/// `true` pour les fichiers générés, exclus de la couverture.
bool isGeneratedFile(String path) {
  return path.endsWith('.g.dart') ||
      path.endsWith('.freezed.dart') ||
      path.endsWith('.mocks.dart') ||
      path.contains('/generated/');
}

/// Parse un rapport LCOV et additionne les lignes `LF` / `LH`.
///
/// Les fichiers pour lesquels [include] renvoie `false` sont ignorés.
CoverageSummary parseLcov(
  String content, {
  bool Function(String sourceFile) include = _notGenerated,
}) {
  var found = 0;
  var hit = 0;
  var current = true;
  for (final rawLine in const LineSplitter().convert(content)) {
    final line = rawLine.trim();
    if (line.startsWith('SF:')) {
      current = include(line.substring(3));
    } else if (!current) {
      continue;
    } else if (line.startsWith('LF:')) {
      found += int.parse(line.substring(3));
    } else if (line.startsWith('LH:')) {
      hit += int.parse(line.substring(3));
    }
  }
  return CoverageSummary(linesFound: found, linesHit: hit);
}

bool _notGenerated(String path) => !isGeneratedFile(path);
