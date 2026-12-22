import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:__app___app/src/app.dart';
import 'package:__app___app/src/config/app_config.dart';
import 'package:__app___app/src/di/injection.dart';
import 'package:__app___app/src/erreurs/erreurs_non_attrapees.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Les erreurs que rien n'attrape sont journalisées, sans donnée
  // personnelle. Un outil de remontée des plantages se branche par
  // `remontee` (voir `erreurs_non_attrapees.dart`).
  poserJournalDesErreurs();
  // Le fichier .env, embarqué dans l'app : une copie de .env.example.
  final config = await AppConfig.load();
  configureDependencies(apiBaseUrl: config.apiBaseUrl);

  runApp(
    ProviderScope(
      // Les cas d'usage des features, branchés sur leur implémentation data.
      overrides: useCaseOverrides(),
      child: const __App__App(),
    ),
  );
}
