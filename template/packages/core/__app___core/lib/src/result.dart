import 'package:equatable/equatable.dart';
import 'package:__app___core/src/failure.dart';

/// Résultat d'une opération qui peut échouer, sans lever d'exception.
///
/// Utiliser le pattern matching pour le consommer :
/// ```dart
/// switch (result) {
///   case Ok(:final value): ...
///   case Err(:final failure): ...
/// }
/// ```
sealed class Result<T> extends Equatable {
  const new();

  /// `true` si le résultat est un succès.
  bool get isOk => this is Ok<T>;

  /// `true` si le résultat est un échec.
  bool get isErr => this is Err<T>;

  /// Réduit le résultat à une seule valeur.
  R fold<R>({
    required R Function(T value) onOk,
    required R Function(Failure failure) onErr,
  }) {
    return switch (this) {
      Ok(:final value) => onOk(value),
      Err(:final failure) => onErr(failure),
    };
  }

  /// Transforme la valeur en cas de succès ; propage l'échec sinon.
  Result<R> map<R>(R Function(T value) transform) {
    return switch (this) {
      Ok(:final value) => Ok(transform(value)),
      Err(:final failure) => Err(failure),
    };
  }
}

/// Succès portant une [value].
final class Ok<T> extends Result<T> {
  /// Crée un succès.
  const new(this.value);

  /// Valeur produite.
  final T value;

  @override
  List<Object?> get props => [value];
}

/// Échec portant une [failure].
final class Err<T> extends Result<T> {
  /// Crée un échec.
  const new(this.failure);

  /// Cause de l'échec.
  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
