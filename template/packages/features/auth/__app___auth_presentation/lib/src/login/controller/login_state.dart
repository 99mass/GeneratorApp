part of 'login_controller.dart';

/// Étapes du formulaire de connexion.
enum LoginStatus {
  /// Formulaire vierge.
  initial,

  /// Requête en cours.
  submitting,

  /// Connexion réussie.
  success,

  /// Connexion échouée.
  failure,
}

/// État de l'écran de connexion.
final class LoginState extends Equatable {
  /// État initial.
  const new initial() : this._(LoginStatus.initial);

  /// Requête en cours.
  const new submitting() : this._(LoginStatus.submitting);

  /// Connexion réussie : [user] est l'utilisateur connecté.
  const new success(User user) : this._(LoginStatus.success, user: user);

  /// Connexion échouée.
  const new failure(Failure failure)
    : this._(LoginStatus.failure, failure: failure);

  const new _(this.status, {this.user, this.failure});

  /// Étape courante.
  final LoginStatus status;

  /// L'utilisateur connecté (si [status] vaut [LoginStatus.success]).
  final User? user;

  /// Cause de l'échec (si [status] vaut [LoginStatus.failure]).
  final Failure? failure;

  /// Message d'erreur du champ e-mail, le cas échéant.
  String? get emailError => _fieldError('email');

  /// Message d'erreur du champ mot de passe, le cas échéant.
  String? get passwordError => _fieldError('password');

  /// Message d'un échec qui ne vise aucun champ, le cas échéant.
  String? get formError => switch (failure) {
    ValidationFailure(field: _?) => null,
    final Failure failure => failure.message,
    null => null,
  };

  String? _fieldError(String field) {
    return switch (failure) {
      final ValidationFailure failure => failure.errorFor(field),
      _ => null,
    };
  }

  @override
  List<Object?> get props => [status, user, failure];
}
