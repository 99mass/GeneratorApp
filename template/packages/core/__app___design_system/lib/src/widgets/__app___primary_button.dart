import 'package:material_ui/material_ui.dart';
import 'package:__app___design_system/src/tokens/__app___colors.dart';

/// Le bouton d'action principal, pleine largeur.
///
/// En envoi ([isLoading]), le libellé laisse place à une roue et le bouton
/// ne répond plus, sans changer de taille. `onPressed: null` le désactive.
class __App__PrimaryButton extends StatelessWidget {
  /// Crée un bouton principal.
  const new({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    super.key,
  });

  /// Texte du bouton.
  final String label;

  /// Action au tap. `null` désactive le bouton.
  final VoidCallback? onPressed;

  /// Envoi en cours : roue à la place du libellé, bouton inactif.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      child: isLoading
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: __App__Colors.onPrimary,
              ),
            )
          : Text(label),
    );
  }
}
