import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:get_it/get_it.dart';
import 'package:__app___app/src/config/version_app.dart';
import 'package:__app___auth_data/__app___auth_data.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';
import 'package:__app___auth_presentation/__app___auth_presentation.dart';
import 'package:__app___network/__app___network.dart';

/// Service locator de l'app.
///
/// Règle : get_it n'est utilisé QUE dans l'app (composition root).
/// Les packages reçoivent leurs dépendances par constructeur.
final GetIt getIt = GetIt.instance;

/// Branche les dépendances sur l'API à [apiBaseUrl].
///
/// [apiClient] remplace le client HTTP, par exemple dans les tests.
void configureDependencies({required Uri apiBaseUrl, ApiClient? apiClient}) {
  getIt
    // Core : le client de l'API.
    ..registerLazySingleton<ApiClient>(
      () =>
          apiClient ??
          ApiClient.create(
            baseUrl: apiBaseUrl.toString(),
            userAgent: userAgentApp(
              systeme: Platform.operatingSystem,
              versionSysteme: Platform.operatingSystemVersion,
            ),
          ),
    )
    // Feature Auth : data -> domain.
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(getIt()),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(remoteDataSource: getIt()),
    )
    ..registerFactory(() => LoginUseCase(getIt()))
    ..registerFactory(() => LogoutUseCase(getIt()))
    ..registerFactory(() => RestoreSessionUseCase(getIt()));
}

/// Les surcharges du `ProviderScope` : chaque cas d'usage déclaré par une
/// presentation reçoit l'instance fournie par get_it.
List<Override> useCaseOverrides() => [
  loginUseCaseProvider.overrideWithValue(getIt<LoginUseCase>()),
  logoutUseCaseProvider.overrideWithValue(getIt<LogoutUseCase>()),
  restoreSessionUseCaseProvider.overrideWithValue(
    getIt<RestoreSessionUseCase>(),
  ),
];
