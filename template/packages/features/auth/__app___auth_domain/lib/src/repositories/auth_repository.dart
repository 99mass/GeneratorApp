import 'package:__app___auth_domain/src/entities/user.dart';
import 'package:__app___auth_domain/src/failures/auth_failures.dart';
import 'package:__app___core/__app___core.dart';

/// Contrat d'accès aux données d'authentification.
///
/// Le domain ne connaît que ce contrat ; il est implémenté dans
/// `__app___auth_data`.
abstract interface class AuthRepository {
  /// Connecte l'utilisateur.
  ///
  /// [InvalidCredentialsFailure] si l'e-mail ou le mot de passe est faux.
  Future<Result<User>> login({required String email, required String password});

  /// L'utilisateur de la session en cours, au lancement de l'app.
  ///
  /// [UnauthorizedFailure] s'il n'y a pas de session, ou si l'API l'a
  /// fermée.
  Future<Result<User>> currentUser();

  /// Ferme la session.
  Future<Result<void>> logout();
}
