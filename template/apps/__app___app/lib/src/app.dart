import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:__app___app/src/router/app_router.dart';
import 'package:__app___design_system/__app___design_system.dart';

/// L'application __DISPLAY_NAME__.
class __App__App extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: '__DISPLAY_NAME__',
      debugShowCheckedModeBanner: false,
      theme: __App__Theme.light(),
      // Les écrans du système (calendrier, sélection) parlent français.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('fr')],
      locale: const Locale('fr'),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
