import 'package:__app___auth_data/src/datasources/auth_remote_data_source.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';
import 'package:__app___core/__app___core.dart';

/// Implémentation de [AuthRepository].
///
/// Connexion en deux appels (`/auth/login`, puis `/auth/me`), échecs
/// techniques traduits en échecs métier : un refus à la connexion devient
/// [InvalidCredentialsFailure].
final class AuthRepositoryImpl implements AuthRepository {
  /// Crée le repository.
  const new({required AuthRemoteDataSource remoteDataSource})
    : _remote = remoteDataSource;

  final AuthRemoteDataSource _remote;

  @override
  Future<Result<User>> login({
    required String email,
    required String password,
  }) async {
    final connexion = await _remote.login(email: email, password: password);
    if (connexion case Err(:final failure)) {
      return Err(switch (failure) {
        UnauthorizedFailure() => const InvalidCredentialsFailure(),
        _ => failure,
      });
    }
    return await currentUser();
  }

  @override
  Future<Result<User>> currentUser() async {
    final result = await _remote.me();
    return result.map((dto) => dto.toDomain());
  }

  @override
  Future<Result<void>> logout() => _remote.logout();
}
