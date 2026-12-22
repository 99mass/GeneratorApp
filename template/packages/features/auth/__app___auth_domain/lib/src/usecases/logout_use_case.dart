import 'package:__app___auth_domain/src/repositories/auth_repository.dart';
import 'package:__app___core/__app___core.dart';

/// Déconnecte l'utilisateur courant.
class LogoutUseCase implements UseCase<void, NoParams> {
  /// Crée le cas d'usage.
  const new(this._repository);

  final AuthRepository _repository;

  @override
  Future<Result<void>> call([NoParams params = const NoParams()]) {
    return _repository.logout();
  }
}
