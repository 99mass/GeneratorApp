import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';
import 'package:__app___core/__app___core.dart';

/// Cas d'usage de reprise de session, à surcharger dans l'app.
final Provider<RestoreSessionUseCase> restoreSessionUseCaseProvider =
    Provider<RestoreSessionUseCase>(
      (ref) => throw UnimplementedError(
        'restoreSessionUseCaseProvider doit être surchargé dans le '
        'ProviderScope de l’app.',
      ),
    );

/// Cas d'usage de déconnexion, à surcharger dans l'app.
final Provider<LogoutUseCase> logoutUseCaseProvider = Provider<LogoutUseCase>(
  (ref) => throw UnimplementedError(
    'logoutUseCaseProvider doit être surchargé dans le ProviderScope de '
    'l’app.',
  ),
);

/// La session de l'app : l'utilisateur connecté, ou `null`.
///
/// En chargement au lancement, le temps de reprendre la session en cours.
final AsyncNotifierProvider<SessionController, User?> sessionProvider =
    AsyncNotifierProvider<SessionController, User?>(SessionController.new);

/// Ouvre, reprend et ferme la session.
final class SessionController extends AsyncNotifier<User?> {
  @override
  Future<User?> build() async {
    final restore = ref.read(restoreSessionUseCaseProvider);
    return switch (await restore()) {
      Ok(:final value) => value,
      Err() => null,
    };
  }

  /// La connexion a réussi : [user] est connecté.
  void open(User user) => state = AsyncData(user);

  /// Ferme la session. L'app oublie l'utilisateur même si l'API n'a pas pu
  /// être prévenue.
  Future<void> close() async {
    await ref.read(logoutUseCaseProvider)();
    if (!ref.mounted) return;
    state = const AsyncData(null);
  }
}
