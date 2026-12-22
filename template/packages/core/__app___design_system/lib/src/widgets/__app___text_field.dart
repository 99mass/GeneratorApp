import 'package:material_ui/material_ui.dart';

/// Un champ de saisie avec son libellé et son message d'erreur.
///
/// L'erreur ([errorText]) s'affiche sous le champ sans effacer la saisie.
class __App__TextField extends StatelessWidget {
  /// Crée un champ.
  const new({
    required this.label,
    this.controller,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
    this.enabled = true,
    super.key,
  });

  /// Le libellé du champ.
  final String label;

  /// Le contrôleur de la saisie.
  final TextEditingController? controller;

  /// Le message d'erreur, affiché sous le champ.
  final String? errorText;

  /// Masque la saisie (mot de passe).
  final bool obscureText;

  /// Le clavier proposé.
  final TextInputType? keyboardType;

  /// L'action du clavier (suivant, valider…).
  final TextInputAction? textInputAction;

  /// Les indices de remplissage automatique (e-mail, mot de passe…).
  final Iterable<String>? autofillHints;

  /// Appelé quand l'utilisateur valide depuis le clavier.
  final ValueChanged<String>? onSubmitted;

  /// Le champ accepte la saisie.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      onSubmitted: onSubmitted,
      enabled: enabled,
      decoration: InputDecoration(labelText: label, errorText: errorText),
    );
  }
}
