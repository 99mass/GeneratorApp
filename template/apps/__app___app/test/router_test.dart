import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:__app___app/src/router/app_router.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';

void main() {
  const user = User(id: '1', email: 'awa@exemple.dev');
  const chargement = AsyncLoading<User?>();
  const deconnecte = AsyncData<User?>(null);
  const connecte = AsyncData<User?>(user);

  test('au lancement, tout mène au démarrage', () {
    expect(
      redirectFor(session: chargement, location: AppRoutes.accueil),
      AppRoutes.demarrage,
    );
    expect(
      redirectFor(session: chargement, location: AppRoutes.demarrage),
      isNull,
    );
  });

  test('sans session, seule la connexion est ouverte', () {
    expect(
      redirectFor(session: deconnecte, location: AppRoutes.accueil),
      AppRoutes.connexion,
    );
    expect(
      redirectFor(session: deconnecte, location: AppRoutes.connexion),
      isNull,
    );
  });

  test('connecté, la connexion et le démarrage mènent à l’accueil', () {
    expect(
      redirectFor(session: connecte, location: AppRoutes.connexion),
      AppRoutes.accueil,
    );
    expect(
      redirectFor(session: connecte, location: AppRoutes.demarrage),
      AppRoutes.accueil,
    );
    expect(redirectFor(session: connecte, location: AppRoutes.accueil), isNull);
  });
}
