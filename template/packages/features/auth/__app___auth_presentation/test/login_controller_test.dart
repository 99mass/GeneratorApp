import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';
import 'package:__app___auth_presentation/__app___auth_presentation.dart';
import 'package:__app___core/__app___core.dart';

class _MockLoginUseCase extends Mock implements LoginUseCase;

void main() {
  late _MockLoginUseCase useCase;
  const user = User(id: '1', email: 'awa@exemple.dev');

  setUpAll(() {
    registerFallbackValue(const LoginParams(email: '', password: ''));
  });

  setUp(() => useCase = _MockLoginUseCase());

  ProviderContainer createContainer() => ProviderContainer.test(
    overrides: [loginUseCaseProvider.overrideWithValue(useCase)],
  );

  // Écouter le provider le garde en vie (autoDispose) et trace ses états.
  List<LoginState> recordStates(ProviderContainer container) {
    final states = <LoginState>[];
    container.listen(loginControllerProvider, (_, next) => states.add(next));
    return states;
  }

  test('état initial', () {
    final container = createContainer();

    expect(container.read(loginControllerProvider), const LoginState.initial());
  });

  test('émet submitting puis success', () async {
    when(() => useCase(any())).thenAnswer((_) async => const Ok(user));
    final container = createContainer();
    final states = recordStates(container);

    await container
        .read(loginControllerProvider.notifier)
        .submit(email: 'awa@exemple.dev', password: 'x');

    expect(states, const [LoginState.submitting(), LoginState.success(user)]);
    verify(
      () => useCase(const LoginParams(email: 'awa@exemple.dev', password: 'x')),
    ).called(1);
  });

  test('émet submitting puis failure', () async {
    when(
      () => useCase(any()),
    ).thenAnswer((_) async => const Err(InvalidCredentialsFailure()));
    final container = createContainer();
    final states = recordStates(container);

    await container
        .read(loginControllerProvider.notifier)
        .submit(email: 'awa@exemple.dev', password: 'faux');

    expect(states.last, const LoginState.failure(InvalidCredentialsFailure()));
    expect(states.last.formError, const InvalidCredentialsFailure().message);
    expect(states.last.emailError, isNull);
  });

  test('ignore un second envoi pendant le premier', () async {
    final reponse = Completer<Result<User>>();
    when(() => useCase(any())).thenAnswer((_) => reponse.future);
    final container = createContainer();
    recordStates(container);
    final controller = container.read(loginControllerProvider.notifier);

    final premier = controller.submit(email: 'a@b.dev', password: 'x');
    await controller.submit(email: 'a@b.dev', password: 'x');
    reponse.complete(const Ok(user));
    await premier;

    verify(() => useCase(any())).called(1);
  });

  test('les erreurs de champ restent sous leur champ', () {
    const email = LoginState.failure(
      ValidationFailure('E-mail invalide', field: 'email'),
    );
    const password = LoginState.failure(
      ValidationFailure('Mot de passe requis', field: 'password'),
    );

    expect(email.emailError, 'E-mail invalide');
    expect(email.passwordError, isNull);
    expect(email.formError, isNull);
    expect(password.passwordError, 'Mot de passe requis');
    expect(const LoginState.initial().formError, isNull);
  });

  test('sans surcharge, le cas d’usage explique quoi faire', () {
    final container = ProviderContainer.test();

    expect(
      () => container.read(loginUseCaseProvider),
      throwsA(anything),
    );
  });
}
