import 'package:__app___tooling/__app___tooling.dart';
import 'package:test/test.dart';

const _lcov = '''
SF:lib/src/a.dart
DA:1,1
LF:10
LH:8
end_of_record
SF:lib/src/a.g.dart
LF:100
LH:0
end_of_record
SF:lib/src/b.dart
LF:10
LH:10
end_of_record
''';

void main() {
  group('parseLcov', () {
    test('additionne LF/LH en ignorant les fichiers générés', () {
      final summary = parseLcov(_lcov);

      expect(summary.linesFound, 20);
      expect(summary.linesHit, 18);
      expect(summary.percent, 90);
    });

    test('filtre personnalisé', () {
      final summary = parseLcov(_lcov, include: (f) => f.endsWith('b.dart'));

      expect(summary.percent, 100);
      expect(summary.linesFound, 10);
    });
  });

  test('CoverageSummary vide vaut 100 % et s’additionne', () {
    const a = CoverageSummary(linesFound: 4, linesHit: 1);

    expect(CoverageSummary.empty.percent, 100);
    expect((CoverageSummary.empty + a).percent, 25);
  });

  test('isGeneratedFile', () {
    expect(isGeneratedFile('a.freezed.dart'), isTrue);
    expect(isGeneratedFile('a.mocks.dart'), isTrue);
    expect(isGeneratedFile('lib/generated/l10n.dart'), isTrue);
    expect(isGeneratedFile('lib/a.dart'), isFalse);
  });

  group('checksCoverage', () {
    test('un package testé et non exclu est contrôlé', () {
      expect(checksCoverage('a', testFileCount: 3), isTrue);
      expect(checksCoverage('a', testFileCount: 0), isFalse);
      expect(
        checksCoverage(
          '__app___app',
          testFileCount: 3,
          excluded: {'__app___app'},
        ),
        isFalse,
      );
    });

    test('avec only, seuls ces packages le sont', () {
      expect(checksCoverage('a', testFileCount: 3, only: {'a', 'b'}), isTrue);
      expect(checksCoverage('c', testFileCount: 3, only: {'a', 'b'}), isFalse);
      expect(
        checksCoverage('a', testFileCount: 0, only: {'a'}),
        isFalse,
        reason: 'sans tests, rien à contrôler',
      );
      expect(
        checksCoverage('a', testFileCount: 3, excluded: {'a'}, only: {'a'}),
        isFalse,
      );
      expect(checksCoverage('a', testFileCount: 3, only: {}), isFalse);
    });
  });
}
