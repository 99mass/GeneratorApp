import 'dart:io';

import 'package:dio/dio.dart';
import 'package:__app___core/__app___core.dart';

/// Convertit une [DioException] en [Failure].
Failure mapDioException(DioException error) {
  return switch (error.type) {
    // La connexion ne s'est pas établie : rien n'est parti.
    DioExceptionType.connectionTimeout => const NetworkFailure(),
    // La requête a pu partir : envoi interrompu ou réponse perdue.
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => const NetworkFailure.responseLost(),
    DioExceptionType.connectionError => _connexion(error),
    DioExceptionType.badResponse => _mapBadResponse(error.response),
    DioExceptionType.cancel => const UnexpectedFailure('Requête annulée'),
    // Connexion coupée pendant l'envoi ou avant la réponse : la requête a pu
    // aboutir.
    DioExceptionType.unknown
        when error.error is SocketException || error.error is HttpException =>
      const NetworkFailure.responseLost(),
    DioExceptionType.transformTimeout ||
    DioExceptionType.badCertificate ||
    DioExceptionType.unknown => UnexpectedFailure(
      error.message ?? 'Erreur inattendue',
    ),
  };
}

/// Sans réseau, ou serveur injoignable, rien n'est parti. Une connexion
/// coupée en cours de route laisse le doute : la requête a pu aboutir.
NetworkFailure _connexion(DioException error) {
  final cause = '${error.error ?? error.message ?? ''}'.toLowerCase();
  const avantEnvoi = [
    'failed host lookup',
    'network is unreachable',
    'connection refused',
    'no route to host',
    'no address associated',
    'nodename nor servname',
  ];
  return avantEnvoi.any(cause.contains)
      ? const NetworkFailure()
      : const NetworkFailure.responseLost();
}

Failure _mapBadResponse(Response<Object?>? response) {
  final statusCode = response?.statusCode;
  final data = response?.data;
  if (statusCode == 401 || statusCode == 403) {
    return UnauthorizedFailure(motifDeRefus(data) ?? 'Accès non autorisé');
  }
  if (statusCode == 422) return _validation(data);
  return ServerFailure(
    motifDeRefus(data) ?? _refusSansMotif(statusCode),
    statusCode: statusCode,
    code: codeDeRefus(data),
  );
}

/// Ce que l'app dit d'un refus [statusCode] sans motif lisible.
String _refusSansMotif(int? statusCode) => switch (statusCode) {
  404 => 'Introuvable sur le serveur.',
  409 => 'Le serveur a refusé : cela entre en conflit avec ses données.',
  final int code when code >= 400 && code < 500 =>
    'Le serveur a refusé la demande.',
  _ => 'Erreur serveur',
};

/// Le code d'erreur de l'API dans le corps [data] d'une réponse :
/// `{"code": …}`, ou `{"detail": {"code": …}}` ; `null` sans code.
String? codeDeRefus(Object? data) {
  return switch (data) {
    {'code': final String code} => code,
    {'detail': {'code': final String code}} => code,
    _ => null,
  };
}

/// Le motif d'un refus de l'API dans le corps [data] d'une réponse :
/// `detail` (un texte, ou un objet qui porte `message`), sinon `message` ;
/// `null` sans motif.
String? motifDeRefus(Object? data) {
  return switch (data) {
    {'detail': final String detail} when detail.isNotEmpty => detail,
    {'detail': {'message': final String message}} when message.isNotEmpty =>
      message,
    {'message': final String message} when message.isNotEmpty => message,
    _ => null,
  };
}

/// Message général d'un refus 422 qui vise des champs.
const String verifierLesChamps = 'Vérifiez les champs signalés.';

/// Un refus 422 : un message (`{"detail": "…"}`), ou une erreur par champ
/// (`{"detail": [{"loc": ["body", "email"], "msg": "…"}]}`, format
/// FastAPI / Pydantic).
///
/// Le champ est le chemin de `loc` sans sa source (`body`, `query`…) :
/// `["body", "adresse", "ville"]` donne `adresse.ville`. Une seule erreur par
/// champ, la première.
ValidationFailure _validation(Object? data) {
  final detail = data is Map ? data['detail'] : null;
  if (detail is! List) {
    return ValidationFailure(motifDeRefus(data) ?? verifierLesChamps);
  }
  final champs = <String, String>{};
  final generales = <String>[];
  for (final erreur in detail.whereType<Map<Object?, Object?>>()) {
    final message = switch (erreur['msg']) {
      final String msg when msg.isNotEmpty => msg,
      _ => 'Valeur invalide.',
    };
    final champ = _champ(erreur['loc']);
    if (champ == null) {
      generales.add(message);
    } else {
      champs.putIfAbsent(champ, () => message);
    }
  }
  return ValidationFailure(
    generales.isNotEmpty ? generales.first : verifierLesChamps,
    fields: champs,
  );
}

const Set<String> _sources = {'body', 'query', 'path', 'header', 'cookie'};

String? _champ(Object? loc) {
  if (loc is! List || loc.isEmpty) return null;
  final chemin = [
    for (final (i, part) in loc.indexed)
      if (!(i == 0 && _sources.contains(part))) '$part',
  ];
  return chemin.isEmpty ? null : chemin.join('.');
}
