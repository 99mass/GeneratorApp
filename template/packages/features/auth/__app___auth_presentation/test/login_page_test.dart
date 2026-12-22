import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

  Future<List<User>> pump(WidgetTester tester) async {
    final connectes = <User>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [loginUseCaseProvider.overrideWithValue(useCase)],
        child: MaterialApp(
          home: LoginPage(onLoggedIn: connectes.add, title: 'Bienvenue'),
        ),
      ),
    );
    return connectes;
  }

  Future<void> saisir(WidgetTester tester, String email, String mdp) async {
    await tester.enterText(find.byType(TextField).first, email);
    await tester.enterText(find.byType(TextField).last, mdp);
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
  }

  testWidgets('une connexion réussie appelle onLoggedIn', (tester) async {
    when(() => useCase(any())).thenAnswer((_) async => const Ok(user));
    final connectes = await pump(tester);

    expect(find.text('Bienvenue'), findsOneWidget);
    await saisir(tester, 'awa@exemple.dev', 'secret');

    expect(connectes, [user]);
    verify(
      () => useCase(
        const LoginParams(email: 'awa@exemple.dev', password: 'secret'),
      ),
    ).called(1);
  });

  testWidgets('une erreur de champ s’affiche sous le champ', (tester) async {
    when(() => useCase(any())).thenAnswer(
      (_) async => const Err(
        ValidationFailure(EmailAddress.invalidMessage, field: 'email'),
      ),
    );
    final connectes = await pump(tester);

    await saisir(tester, 'pas-un-email', 'secret');

    expect(find.text(EmailAddress.invalidMessage), findsOneWidget);
    expect(connectes, isEmpty);
  });

  testWidgets('un refus s’affiche sous le formulaire', (tester) async {
    when(
      () => useCase(any()),
    ).thenAnswer((_) async => const Err(InvalidCredentialsFailure()));
    await pump(tester);

    await saisir(tester, 'awa@exemple.dev', 'faux');

    expect(find.text(const InvalidCredentialsFailure().message), findsOneWidget);
  });

  testWidgets('le clavier valide le formulaire', (tester) async {
    when(() => useCase(any())).thenAnswer((_) async => const Ok(user));
    final connectes = await pump(tester);

    await tester.enterText(find.byType(TextField).first, 'awa@exemple.dev');
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(connectes, [user]);
  });
}
