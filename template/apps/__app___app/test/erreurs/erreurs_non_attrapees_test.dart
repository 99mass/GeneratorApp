import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:__app___app/src/erreurs/erreurs_non_attrapees.dart';

void main() {
  group('les erreurs non attrapées', () {
    late FlutterExceptionHandler? duTest;
    late ErrorCallback? dePlateforme;
    final journal = <(String, StackTrace?)>[];
    final remontees = <Object>[];

    setUp(() {
      duTest = FlutterError.onError;
      dePlateforme = PlatformDispatcher.instance.onError;
      journal.clear();
      remontees.clear();
    });

    tearDown(() {
      FlutterError.onError = duTest;
      PlatformDispatcher.instance.onError = dePlateforme;
    });

    void poser() => poserJournalDesErreurs(
      journal: (message, pile) => journal.add((message, pile)),
      remontee: (erreur, _) => remontees.add(erreur),
    );

    test('une erreur du framework : son type et sa pile, jamais son '
        'message ; le traitement d’avant continue', () {
      final vues = <FlutterErrorDetails>[];
      FlutterError.onError = vues.add;
      poser();

      final pile = StackTrace.current;
      final details = FlutterErrorDetails(
        exception: StateError('Awa Diop, matricule 12345'),
        stack: pile,
        library: 'widgets library',
      );
      FlutterError.onError!(details);

      expect(journal, hasLength(1));
      final (message, pileJournal) = journal.single;
      expect(message, 'Erreur non attrapée (widgets library) : StateError');
      expect(message, isNot(contains('Awa')));
      expect(message, isNot(contains('12345')));
      expect(pileJournal, pile);
      expect(remontees, [details.exception]);
      expect(vues, [details]);
    });

    test('une erreur asynchrone : journalisée, puis rendue au moteur comme '
        'avant', () {
      PlatformDispatcher.instance.onError = null;
      poser();

      final erreur = ArgumentError('awa.diop@exemple.sn');
      final traitee = PlatformDispatcher.instance.onError!(
        erreur,
        StackTrace.empty,
      );

      expect(traitee, isFalse);
      expect(
        journal.single.$1,
        'Erreur non attrapée (asynchrone) : '
        'ArgumentError',
      );
      expect(journal.single.$1, isNot(contains('awa')));
      expect(remontees, [erreur]);
    });

    test('un traitement asynchrone déjà posé garde sa réponse', () {
      final vues = <Object>[];
      PlatformDispatcher.instance.onError = (erreur, _) {
        vues.add(erreur);
        return true;
      };
      poserJournalDesErreurs(
        journal: (message, pile) => journal.add((message, pile)),
      );

      final erreur = Exception('x');
      expect(
        PlatformDispatcher.instance.onError!(erreur, StackTrace.empty),
        isTrue,
      );
      expect(vues, [erreur]);
      expect(journal, hasLength(1));
    });

    test('le journal par défaut ne lève rien', () {
      expect(
        () => journaliserErreur('Erreur non attrapée : X', StackTrace.empty),
        returnsNormally,
      );
    });
  });
}
