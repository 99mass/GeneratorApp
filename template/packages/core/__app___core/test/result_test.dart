import 'package:__app___core/__app___core.dart';
import 'package:test/test.dart';

void main() {
  group('Result', () {
    test('Ok expose sa valeur et isOk', () {
      const Result<int> result = Ok(42);

      expect(result.isOk, isTrue);
      expect(result.isErr, isFalse);
      expect(result, equals(const Ok(42)));
    });

    test('Err expose son échec et isErr', () {
      const Result<int> result = Err(NetworkFailure());

      expect(result.isErr, isTrue);
      expect(result.isOk, isFalse);
      expect(result, equals(const Err<int>(NetworkFailure())));
    });

    test('fold appelle la bonne branche', () {
      const Result<int> ok = Ok(2);
      const Result<int> err = Err(UnexpectedFailure('boom'));

      expect(ok.fold(onOk: (v) => 'ok $v', onErr: (f) => f.message), 'ok 2');
      expect(err.fold(onOk: (v) => 'ok $v', onErr: (f) => f.message), 'boom');
    });

    test('map transforme un succès et propage un échec', () {
      const Result<int> ok = Ok(2);
      const Result<int> err = Err(NetworkFailure());

      expect(ok.map((v) => v * 10), equals(const Ok(20)));
      expect(err.map((v) => v * 10), equals(const Err<int>(NetworkFailure())));
    });
  });

  group('Failure', () {
    test('ServerFailure compare message et statusCode', () {
      expect(
        const ServerFailure('x', statusCode: 500),
        equals(const ServerFailure('x', statusCode: 500)),
      );
      expect(
        const ServerFailure('x', statusCode: 500),
        isNot(equals(const ServerFailure('x', statusCode: 502))),
      );
    });

    test('ValidationFailure porte le champ en erreur', () {
      const failure = ValidationFailure('invalide', field: 'email');

      expect(failure.field, 'email');
      expect(failure.errorFor('email'), 'invalide');
      expect(failure.errorFor('nom'), isNull);
      expect(failure.fieldNames, ['email']);
    });

    test('ValidationFailure : un refus 422 sur plusieurs champs', () {
      const failure = ValidationFailure(
        'Vérifiez les champs signalés.',
        fields: {
          'prenom': 'Renseignez le prénom.',
          'email': 'E-mail invalide.',
        },
      );

      expect(failure.errorFor('prenom'), 'Renseignez le prénom.');
      expect(failure.errorFor('email'), 'E-mail invalide.');
      expect(failure.errorFor('telephone'), isNull);
      expect(failure.fieldNames, ['prenom', 'email']);
      expect(
        failure,
        isNot(equals(const ValidationFailure('Vérifiez les champs signalés.'))),
      );
    });

    test('une réponse perdue se distingue d’une requête jamais partie', () {
      expect(const NetworkFailure().outcomeUnknown, isFalse);
      expect(const NetworkFailure.responseLost().outcomeUnknown, isTrue);
      expect(
        const NetworkFailure().props,
        isNot(const NetworkFailure.responseLost().props),
      );
    });

    test('les échecs ont un message par défaut', () {
      expect(const NetworkFailure().message, isNotEmpty);
      expect(const UnauthorizedFailure().message, isNotEmpty);
      expect(const UnexpectedFailure().message, isNotEmpty);
    });
  });

  test('NoParams est égal à lui-même', () {
    expect(const NoParams(), equals(const NoParams()));
  });
}
