import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:__app___auth_presentation/__app___auth_presentation.dart';
import 'package:__app___design_system/__app___design_system.dart';

/// L'accueil, une fois connecté. À remplacer par le premier écran de l'app.
class HomePage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('__DISPLAY_NAME__'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(sessionProvider.notifier).close(),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(__App__Spacing.lg),
          child: Text(
            'Bonjour ${user?.label ?? ''}',
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
