import 'package:equatable/equatable.dart';
import 'package:__app___auth_domain/src/entities/email_address.dart';
import 'package:__app___auth_domain/src/entities/user.dart';
import 'package:__app___auth_domain/src/repositories/auth_repository.dart';
import 'package:__app___core/__app___core.dart';

/// Paramètres de [LoginUseCase].
final class LoginParams extends Equatable {
  /// Crée les paramètres de connexion.
  const new({required this.email, required this.password});

  /// E-mail saisi.
  final String email;

  /// Mot de passe saisi.
  final String password;

  @override
  List<Object?> get props => [email, password];
}

/// Connecte un utilisateur après validation des règles métier.
///
/// Seuls la forme de l'e-mail et la présence du mot de passe sont vérifiées
/// avant l'envoi : les règles du mot de passe sont celles du serveur.
class LoginUseCase implements UseCase<User, LoginParams> {
  /// Crée le cas d'usage.
  const new(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<User>> call(LoginParams params) async {
    final email = params.email.trim();
    if (!EmailAddress.isValid(email)) {
      return const Err(
        ValidationFailure(EmailAddress.invalidMessage, field: 'email'),
      );
    }
    if (params.password.isEmpty) {
      return const Err(
        ValidationFailure('Saisissez votre mot de passe.', field: 'password'),
      );
    }
    return await _repository.login(email: email, password: params.password);
  }
}
