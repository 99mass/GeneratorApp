import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:__app___design_system/__app___design_system.dart';

Future<void> _pump(WidgetTester tester, Widget child) {
  return tester.pumpWidget(
    MaterialApp(
      theme: __App__Theme.light(),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('__App__Theme', () {
    test('le thème clair suit les couleurs de la charte', () {
      final theme = __App__Theme.light();

      expect(theme.colorScheme.primary, __App__Colors.primary);
      expect(theme.colorScheme.error, __App__Colors.danger);
      expect(theme.scaffoldBackgroundColor, __App__Colors.background);
    });

    test('les espacements suivent une échelle croissante', () {
      expect(
        [
          __App__Spacing.xs,
          __App__Spacing.sm,
          __App__Spacing.md,
          __App__Spacing.lg,
          __App__Spacing.xl,
        ],
        orderedEquals(<double>[4, 8, 16, 24, 32]),
      );
      expect(__App__Radius.sm, lessThan(__App__Radius.md));
      expect(__App__Radius.md, lessThan(__App__Radius.lg));
    });
  });

  group('__App__PrimaryButton', () {
    testWidgets('affiche son libellé et répond au tap', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        __App__PrimaryButton(label: 'Valider', onPressed: () => taps++),
      );

      await tester.tap(find.text('Valider'));

      expect(taps, 1);
    });

    testWidgets('en envoi : une roue, et le tap ne fait rien', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        __App__PrimaryButton(
          label: 'Valider',
          onPressed: () => taps++,
          isLoading: true,
        ),
      );

      expect(find.text('Valider'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(FilledButton));
      expect(taps, 0);
    });
  });

  testWidgets('__App__TextField : libellé, saisie et erreur', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? valide;
    await _pump(
      tester,
      __App__TextField(
        label: 'E-mail',
        controller: controller,
        errorText: 'Adresse invalide',
        onSubmitted: (value) => valide = value,
      ),
    );

    await tester.enterText(find.byType(TextField), 'awa@exemple.dev');
    await tester.testTextInput.receiveAction(TextInputAction.done);

    expect(find.text('E-mail'), findsOneWidget);
    expect(find.text('Adresse invalide'), findsOneWidget);
    expect(controller.text, 'awa@exemple.dev');
    expect(valide, 'awa@exemple.dev');
  });

  group('états', () {
    testWidgets('chargement : une roue', (tester) async {
      await _pump(tester, const __App__LoadingView());

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('erreur : le message, et « Réessayer » s’il est '
        'proposé', (tester) async {
      var relances = 0;
      await _pump(
        tester,
        __App__ErrorView(message: 'Hors connexion', onRetry: () => relances++),
      );

      await tester.tap(find.text('Réessayer'));

      expect(find.text('Hors connexion'), findsOneWidget);
      expect(relances, 1);
    });

    testWidgets('erreur sans relance : pas de bouton', (tester) async {
      await _pump(tester, const __App__ErrorView(message: 'Introuvable'));

      expect(find.text('Réessayer'), findsNothing);
    });

    testWidgets('vide : le message', (tester) async {
      await _pump(tester, const __App__EmptyView(message: 'Aucun élément'));

      expect(find.text('Aucun élément'), findsOneWidget);
    });
  });
}
