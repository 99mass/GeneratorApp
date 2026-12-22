import 'package:__app___core/__app___core.dart';

/// L'e-mail ou le mot de passe est incorrect.
///
/// Le message ne dit pas lequel des deux.
final class InvalidCredentialsFailure extends Failure {
  /// Crée un [InvalidCredentialsFailure].
  const new([super.message = 'E-mail ou mot de passe incorrect.']);
}
