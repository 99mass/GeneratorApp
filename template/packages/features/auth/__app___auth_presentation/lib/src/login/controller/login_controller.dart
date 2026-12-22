import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';
import 'package:__app___core/__app___core.dart';

part 'login_state.dart';

/// Cas d'usage de connexion.
///
/// La presentation ne connaît pas la data : chaque app DOIT surcharger ce
/// provider dans son `ProviderScope`.
final Provider<LoginUseCase> loginUseCaseProvider = Provider<LoginUseCase>(
  (ref) => throw UnimplementedError(
    'loginUseCaseProvider doit être surchargé dans le ProviderScope de l’app.',
  ),
);

/// État de l'écran de connexion, libéré dès que l'écran disparaît.
final NotifierProvider<LoginController, LoginState> loginControllerProvider =
    NotifierProvider.autoDispose<LoginController, LoginState>(
      LoginController.new,
    );

/// Logique de l'écran de connexion.
final class LoginController extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState.initial();

  /// Soumet le formulaire. Ignoré pendant un envoi.
  Future<void> submit({required String email, required String password}) async {
    if (state.status == LoginStatus.submitting) return;
    state = const LoginState.submitting();

    final login = ref.read(loginUseCaseProvider);
    final result = await login(LoginParams(email: email, password: password));
    if (!ref.mounted) return;

    state = switch (result) {
      Ok(:final value) => LoginState.success(value),
      Err(:final failure) => LoginState.failure(failure),
    };
  }
}
