import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:__app___app/src/app.dart';
import 'package:__app___app/src/di/injection.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';
import 'package:__app___auth_presentation/__app___auth_presentation.dart';
import 'package:__app___core/__app___core.dart';
import 'package:__app___network/__app___network.dart';

class _MockLogin extends Mock implements LoginUseCase;

class _MockLogout extends Mock implements LogoutUseCase;

class _MockRestore extends Mock implements RestoreSessionUseCase;

void main() {
  const user = User(id: '1', email: 'awa@exemple.dev', displayName: 'Awa');
  late _MockLogin login;
  late _MockLogout logout;
  late _MockRestore restore;

  setUpAll(() {
    registerFallbackValue(const LoginParams(email: '', password: ''));
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    login = _MockLogin();
    logout = _MockLogout();
    restore = _MockRestore();
    when(() => logout(any())).thenAnswer((_) async => const Ok(null));
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          loginUseCaseProvider.overrideWithValue(login),
          logoutUseCaseProvider.overrideWithValue(logout),
          restoreSessionUseCaseProvider.overrideWithValue(restore),
        ],
        child: const __App__App(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sans session : connexion, accueil, puis déconnexion', (
    tester,
  ) async {
    when(
      () => restore(any()),
    ).thenAnswer((_) async => const Err(UnauthorizedFailure()));
    when(() => login(any())).thenAnswer((_) async => const Ok(user));
    await pump(tester);

    expect(find.text('Se connecter'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'awa@exemple.dev');
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    expect(find.text('Bonjour Awa'), findsOneWidget);

    await tester.tap(find.byTooltip('Se déconnecter'));
    await tester.pumpAndSettle();

    expect(find.text('Se connecter'), findsOneWidget);
    verify(() => logout(any())).called(1);
  });

  testWidgets('une session en cours ouvre directement l’accueil', (
    tester,
  ) async {
    when(() => restore(any())).thenAnswer((_) async => const Ok(user));
    await pump(tester);

    expect(find.text('Bonjour Awa'), findsOneWidget);
  });

  test('l’injection fournit les cas d’usage des features', () async {
    addTearDown(getIt.reset);
    configureDependencies(
      apiBaseUrl: Uri.parse('https://api.exemple.dev'),
      apiClient: ApiClient.create(baseUrl: 'https://api.exemple.dev'),
    );

    expect(getIt<LoginUseCase>(), isA<LoginUseCase>());
    expect(useCaseOverrides(), hasLength(3));
  });
}
