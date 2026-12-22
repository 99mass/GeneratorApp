import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:__app___app/src/home/home_page.dart';
import 'package:__app___app/src/home/splash_page.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';
import 'package:__app___auth_presentation/__app___auth_presentation.dart';

/// Les adresses de l'app.
abstract final class AppRoutes {
  /// Le temps de reprendre la session, au lancement.
  static const String demarrage = '/demarrage';

  /// La connexion.
  static const String connexion = '/connexion';

  /// L'accueil, une fois connecté.
  static const String accueil = '/';
}

/// Où aller depuis [location], selon la [session].
///
/// Sans session, seule la connexion est ouverte ; une fois connecté, la
/// connexion et le démarrage mènent à l'accueil. `null` : rester.
String? redirectFor({
  required AsyncValue<User?> session,
  required String location,
}) {
  if (session.isLoading && !session.hasValue) {
    return location == AppRoutes.demarrage ? null : AppRoutes.demarrage;
  }
  if (session.value == null) {
    return location == AppRoutes.connexion ? null : AppRoutes.connexion;
  }
  return switch (location) {
    AppRoutes.connexion || AppRoutes.demarrage => AppRoutes.accueil,
    _ => null,
  };
}

/// La navigation de l'app, recalculée à chaque changement de session.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.demarrage,
    redirect: (context, state) => redirectFor(
      session: ref.read(sessionProvider),
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(
        path: AppRoutes.demarrage,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.connexion,
        builder: (context, state) => LoginPage(
          title: '__DISPLAY_NAME__',
          onLoggedIn: ref.read(sessionProvider.notifier).open,
        ),
      ),
      GoRoute(
        path: AppRoutes.accueil,
        builder: (context, state) => const HomePage(),
      ),
    ],
  );
  ref
    ..listen(sessionProvider, (_, _) => router.refresh())
    ..onDispose(router.dispose);
  return router;
});
