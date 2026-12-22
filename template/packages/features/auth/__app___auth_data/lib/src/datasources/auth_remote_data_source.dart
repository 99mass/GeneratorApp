import 'package:__app___auth_data/src/models/user_dto.dart';
import 'package:__app___core/__app___core.dart';
import 'package:__app___network/__app___network.dart';

/// Accès distant (API REST) aux données d'authentification.
///
/// Les routes sont un point de départ : les adapter au contrat de l'API.
/// La session (cookie ou jeton) est portée par l'`ApiClient` et ses
/// intercepteurs, configurés dans l'app.
abstract interface class AuthRemoteDataSource {
  /// `POST /auth/login` : ouvre la session.
  Future<Result<void>> login({required String email, required String password});

  /// `GET /auth/me` : qui est connecté.
  Future<Result<UserDto>> me();

  /// `POST /auth/logout` : ferme la session côté API.
  Future<Result<void>> logout();
}

/// Implémentation de [AuthRemoteDataSource] basée sur [ApiClient].
final class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  /// Crée la data source.
  const new(this._client);

  final ApiClient _client;

  @override
  Future<Result<void>> login({
    required String email,
    required String password,
  }) async {
    final result = await _client.postJson(
      '/auth/login',
      body: {'email': email, 'password': password},
    );
    return result.map((_) {});
  }

  @override
  Future<Result<UserDto>> me() async {
    final result = await _client.getJson('/auth/me');
    return switch (result) {
      Ok(:final value) => _parseUser(value),
      Err(:final failure) => Err(failure),
    };
  }

  @override
  Future<Result<void>> logout() async {
    final result = await _client.postJson('/auth/logout');
    return result.map((_) {});
  }

  Result<UserDto> _parseUser(Json json) {
    try {
      return Ok(UserDto.fromJson(json));
    } on FormatException {
      return const Err(UnexpectedFailure('Réponse /auth/me illisible'));
    }
  }
}
