import 'package:__app___auth_domain/src/entities/user.dart';
import 'package:__app___auth_domain/src/repositories/auth_repository.dart';
import 'package:__app___core/__app___core.dart';

/// Reprend la session en cours au lancement de l'app.
///
/// Un échec veut dire : pas de session, il faut se connecter.
class RestoreSessionUseCase implements UseCase<User, NoParams> {
  /// Crée le cas d'usage.
  const new(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<User>> call([NoParams params = const NoParams()]) {
    return _repository.currentUser();
  }
}
