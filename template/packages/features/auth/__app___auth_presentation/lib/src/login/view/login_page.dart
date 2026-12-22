import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';
import 'package:__app___auth_presentation/src/login/controller/login_controller.dart';
import 'package:__app___design_system/__app___design_system.dart';

/// L'écran de connexion.
///
/// Il ne connaît pas les routes de l'app : une connexion réussie est
/// signalée par [onLoggedIn], et l'app décide où aller.
class LoginPage extends ConsumerStatefulWidget {
  /// Crée l'écran.
  const new({required this.onLoggedIn, this.title, super.key});

  /// Appelé avec l'utilisateur, une fois connecté.
  final ValueChanged<User> onLoggedIn;

  /// Le titre affiché au-dessus du formulaire.
  final String? title;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() => ref
      .read(loginControllerProvider.notifier)
      .submit(email: _email.text, password: _password.text);

  @override
  Widget build(BuildContext context) {
    ref.listen(loginControllerProvider, (_, state) {
      if (state case LoginState(status: LoginStatus.success, :final user?)) {
        widget.onLoggedIn(user);
      }
    });
    final state = ref.watch(loginControllerProvider);
    final envoi = state.status == LoginStatus.submitting;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(__App__Spacing.lg),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.title ?? 'Connexion',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: __App__Spacing.lg),
                  __App__TextField(
                    label: 'E-mail',
                    controller: _email,
                    errorText: state.emailError,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    enabled: !envoi,
                  ),
                  const SizedBox(height: __App__Spacing.md),
                  __App__TextField(
                    label: 'Mot de passe',
                    controller: _password,
                    errorText: state.passwordError,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _submit(),
                    enabled: !envoi,
                  ),
                  if (state.formError case final message?) ...[
                    const SizedBox(height: __App__Spacing.md),
                    Text(
                      message,
                      style: const TextStyle(color: __App__Colors.danger),
                    ),
                  ],
                  const SizedBox(height: __App__Spacing.lg),
                  __App__PrimaryButton(
                    label: 'Se connecter',
                    isLoading: envoi,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
