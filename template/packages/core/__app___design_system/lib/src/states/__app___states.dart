import 'package:material_ui/material_ui.dart';
import 'package:__app___design_system/src/tokens/__app___colors.dart';
import 'package:__app___design_system/src/tokens/__app___spacing.dart';

/// Un écran en chargement : une roue au centre.
class __App__LoadingView extends StatelessWidget {
  /// Crée la vue.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

/// Un écran en erreur : le [message], et « Réessayer » si [onRetry] est
/// donné.
class __App__ErrorView extends StatelessWidget {
  /// Crée la vue.
  const new({required this.message, this.onRetry, super.key});

  /// Ce qui s'est passé, lisible par l'utilisateur.
  final String message;

  /// Relance l'action qui a échoué.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(__App__Spacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: __App__Colors.danger),
            const SizedBox(height: __App__Spacing.sm),
            Text(message, textAlign: TextAlign.center),
            if (onRetry case final onRetry?) ...[
              const SizedBox(height: __App__Spacing.md),
              TextButton(onPressed: onRetry, child: const Text('Réessayer')),
            ],
          ],
        ),
      ),
    );
  }
}

/// Une liste ou un écran sans contenu : le [message] qui le dit.
class __App__EmptyView extends StatelessWidget {
  /// Crée la vue.
  const new({required this.message, super.key});

  /// Ce que l'utilisateur doit savoir de ce vide.
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(__App__Spacing.lg),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: __App__Colors.inkMuted),
        ),
      ),
    );
  }
}
