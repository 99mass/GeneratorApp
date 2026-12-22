import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';
import 'package:__app___auth_presentation/__app___auth_presentation.dart';
import 'package:__app___core/__app___core.dart';

class _MockRestore extends Mock implements RestoreSessionUseCase;

class _MockLogout extends Mock implements LogoutUseCase;

void main() {
  late _MockRestore restore;
  late _MockLogout logout;
  const user = User(id: '1', email: 'awa@exemple.dev');

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() {
    restore = _MockRestore();
    logout = _MockLogout();
    when(() => logout(any())).thenAnswer((_) async => const Ok(null));
  });

  ProviderContainer createContainer() => ProviderContainer.test(
    overrides: [
      restoreSessionUseCaseProvider.overrideWithValue(restore),
      logoutUseCaseProvider.overrideWithValue(logout),
    ],
  );

  test('reprend la session en cours au lancement', () async {
    when(() => restore(any())).thenAnswer((_) async => const Ok(user));
    final container = createContainer();

    expect(await container.read(sessionProvider.future), user);
  });

  test('sans session, personne n’est connecté', () async {
    when(
      () => restore(any()),
    ).thenAnswer((_) async => const Err(UnauthorizedFailure()));
    final container = createContainer();

    expect(await container.read(sessionProvider.future), isNull);
  });

  test('open puis close', () async {
    when(
      () => restore(any()),
    ).thenAnswer((_) async => const Err(UnauthorizedFailure()));
    final container = createContainer();
    await container.read(sessionProvider.future);
    final session = container.read(sessionProvider.notifier)..open(user);
    expect(container.read(sessionProvider).value, user);

    await session.close();
    expect(container.read(sessionProvider).value, isNull);
    verify(() => logout(any())).called(1);
  });

  test('sans surcharge, les cas d’usage expliquent quoi faire', () {
    final container = ProviderContainer.test();

    expect(() => container.read(restoreSessionUseCaseProvider), throwsA(anything));
    expect(() => container.read(logoutUseCaseProvider), throwsA(anything));
  });
}
