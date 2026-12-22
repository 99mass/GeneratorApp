import 'package:equatable/equatable.dart';

/// Erreur métier ou technique, renvoyée dans un `Err` au lieu d'être levée.
///
/// La classe est volontairement ouverte : chaque feature peut définir ses
/// propres échecs (ex. `InvalidCredentialsFailure` dans l'auth).
abstract class Failure extends Equatable {
  /// Crée un échec avec un [message] lisible.
  const new(this.message);

  /// Message destiné aux logs ou, à défaut, à l'utilisateur.
  final String message;

  @override
  List<Object?> get props => [message];
}

/// Le réseau est indisponible ou a expiré.
///
/// Une requête qui n'a pas pu partir ([outcomeUnknown] faux) peut être
/// renvoyée. Une requête partie dont la réponse s'est perdue
/// ([NetworkFailure.responseLost]) a peut-être abouti : une écriture n'est
/// alors jamais rejouée à l'aveugle.
final class NetworkFailure extends Failure {
  /// La requête n'a pas pu partir.
  const new([super.message = 'Connexion réseau indisponible'])
    : outcomeUnknown = false;

  /// La requête a pu partir, mais sa réponse s'est perdue.
  const new responseLost([super.message = 'Réponse du serveur perdue'])
    : outcomeUnknown = true;

  /// La requête a peut-être été traitée par le serveur.
  final bool outcomeUnknown;

  @override
  List<Object?> get props => [message, outcomeUnknown];
}

/// Le serveur a répondu avec une erreur.
final class ServerFailure extends Failure {
  /// Crée un [ServerFailure].
  const new(super.message, {this.statusCode, this.code});

  /// Code HTTP renvoyé par le serveur, s'il existe.
  final int? statusCode;

  /// Le code d'erreur de l'API, s'il en donne un.
  final String? code;

  @override
  List<Object?> get props => [message, statusCode, code];
}

/// L'utilisateur n'est pas authentifié ou pas autorisé (401, 403).
final class UnauthorizedFailure extends Failure {
  /// Crée un [UnauthorizedFailure].
  const new([super.message = 'Accès non autorisé']);
}

/// Une donnée fournie est invalide : une règle locale, ou un refus 422 de
/// l'API.
///
/// L'écran affiche chaque erreur sous son champ, sans effacer la saisie.
/// [message] sert quand aucun champ n'est visé.
final class ValidationFailure extends Failure {
  /// Crée un [ValidationFailure] portant sur un [field], ou sur plusieurs
  /// champs à la fois ([fields] : le nom du champ, puis son message).
  const new(super.message, {this.field, this.fields = const {}});

  /// Nom du champ en erreur, quand il n'y en a qu'un.
  final String? field;

  /// Les erreurs par champ, dans l'ordre de l'API.
  final Map<String, String> fields;

  /// Le message à afficher sous le champ [name], s'il est en erreur.
  String? errorFor(String name) =>
      fields[name] ?? (field == name ? message : null);

  /// Les champs en erreur, dans l'ordre : le premier prend le focus.
  List<String> get fieldNames => [?field, ...fields.keys];

  @override
  List<Object?> get props => [message, field, fields];
}

/// Erreur imprévue (bug, format inattendu, etc.).
final class UnexpectedFailure extends Failure {
  /// Crée un [UnexpectedFailure].
  const new([super.message = 'Erreur inattendue']);
}
