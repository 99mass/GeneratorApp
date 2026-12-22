import 'dart:io';

import 'package:dio/dio.dart';
import 'package:__app___core/__app___core.dart';
import 'package:__app___network/__app___network.dart';
import 'package:test/test.dart';

final RequestOptions _requete = RequestOptions(path: '/x');

DioException _erreur(DioExceptionType type, {Object? error}) =>
    DioException(requestOptions: _requete, type: type, error: error);

DioException _reponse(int statusCode, [Object? data]) => DioException(
  requestOptions: _requete,
  type: DioExceptionType.badResponse,
  response: Response(
    requestOptions: _requete,
    statusCode: statusCode,
    data: data,
  ),
);

void main() {
  group('erreurs réseau', () {
    test('rien n’est parti : NetworkFailure', () {
      expect(
        mapDioException(_erreur(DioExceptionType.connectionTimeout)),
        const NetworkFailure(),
      );
      expect(
        mapDioException(
          _erreur(
            DioExceptionType.connectionError,
            error: 'Failed host lookup: api',
          ),
        ),
        const NetworkFailure(),
      );
    });

    test('la réponse a pu se perdre : NetworkFailure.responseLost', () {
      for (final erreur in [
        _erreur(DioExceptionType.sendTimeout),
        _erreur(DioExceptionType.receiveTimeout),
        _erreur(DioExceptionType.connectionError, error: 'Connection reset'),
        _erreur(
          DioExceptionType.unknown,
          error: const SocketException('reset'),
        ),
      ]) {
        expect(
          mapDioException(erreur),
          const NetworkFailure.responseLost(),
          reason: '${erreur.type}',
        );
      }
    });

    test('annulation et erreurs inconnues : UnexpectedFailure', () {
      expect(
        mapDioException(_erreur(DioExceptionType.cancel)),
        const UnexpectedFailure('Requête annulée'),
      );
      expect(
        mapDioException(_erreur(DioExceptionType.badCertificate)),
        isA<UnexpectedFailure>(),
      );
    });
  });

  group('réponses en erreur', () {
    test('401 et 403 : UnauthorizedFailure, avec le motif du serveur', () {
      expect(mapDioException(_reponse(401)), const UnauthorizedFailure());
      expect(
        mapDioException(_reponse(403, {'detail': 'Compte suspendu'})),
        const UnauthorizedFailure('Compte suspendu'),
      );
    });

    test('422 : une erreur par champ, sans la source de loc', () {
      final failure = mapDioException(
        _reponse(422, {
          'detail': [
            {
              'loc': ['body', 'email'],
              'msg': 'E-mail invalide',
            },
            {
              'loc': ['body', 'email'],
              'msg': 'ignoré',
            },
            {
              'loc': ['body', 'adresse', 'ville'],
              'msg': '',
            },
          ],
        }),
      );

      expect(
        failure,
        const ValidationFailure(
          verifierLesChamps,
          fields: {'email': 'E-mail invalide', 'adresse.ville': 'Valeur invalide.'},
        ),
      );
    });

    test('422 : un message général', () {
      expect(
        mapDioException(_reponse(422, {'detail': 'Trop tard'})),
        const ValidationFailure('Trop tard'),
      );
      expect(
        mapDioException(
          _reponse(422, {
            'detail': [
              {'msg': 'Requête invalide'},
            ],
          }),
        ),
        const ValidationFailure('Requête invalide'),
      );
      expect(
        mapDioException(_reponse(422)),
        const ValidationFailure(verifierLesChamps),
      );
    });

    test('autres statuts : ServerFailure, motif et code du serveur', () {
      expect(
        mapDioException(
          _reponse(409, {
            'detail': {'code': 'conflit', 'message': 'Déjà pris'},
          }),
        ),
        const ServerFailure('Déjà pris', statusCode: 409, code: 'conflit'),
      );
      expect(
        mapDioException(_reponse(400, {'message': 'Refusé', 'code': 'x'})),
        const ServerFailure('Refusé', statusCode: 400, code: 'x'),
      );
      expect(
        mapDioException(_reponse(404)),
        const ServerFailure('Introuvable sur le serveur.', statusCode: 404),
      );
      expect(
        (mapDioException(_reponse(409)) as ServerFailure).message,
        contains('conflit'),
      );
      expect(
        (mapDioException(_reponse(418)) as ServerFailure).message,
        'Le serveur a refusé la demande.',
      );
      expect(
        mapDioException(_reponse(500)),
        const ServerFailure('Erreur serveur', statusCode: 500),
      );
    });
  });
}
