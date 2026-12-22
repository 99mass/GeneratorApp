import 'package:material_ui/material_ui.dart';

/// Les couleurs de __DISPLAY_NAME__, nommées par leur rôle.
///
/// Remplacer ces valeurs par celles de la charte : les écrans n'utilisent
/// que ces rôles, jamais une couleur écrite en dur.
abstract final class __App__Colors {
  /// L'action principale : boutons, liens, éléments actifs.
  static const Color primary = Color(0xFF1F3A5F);

  /// Le texte et les icônes posés sur [primary].
  static const Color onPrimary = Color(0xFFFFFFFF);

  /// L'action secondaire, les accents.
  static const Color secondary = Color(0xFFE07A3F);

  /// Le fond des écrans.
  static const Color background = Color(0xFFF6F7F9);

  /// Le fond des cartes, des champs, des feuilles.
  static const Color surface = Color(0xFFFFFFFF);

  /// Le texte principal.
  static const Color ink = Color(0xFF111827);

  /// Le texte secondaire : légendes, aides.
  static const Color inkMuted = Color(0xFF6B7280);

  /// Les filets et bordures.
  static const Color border = Color(0xFFE5E7EB);

  /// Une erreur, une action irréversible.
  static const Color danger = Color(0xFFC62828);

  /// Une réussite, un état valide.
  static const Color success = Color(0xFF2E7D32);
}
