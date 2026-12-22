/// La forme d'une adresse e-mail, vérifiée avant tout envoi.
///
/// Une vérification de forme seulement : c'est le serveur qui sait si le
/// compte existe.
abstract final class EmailAddress {
  static final RegExp _forme = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Message d'une adresse mal formée.
  static const String invalidMessage =
      'Adresse e-mail invalide. Vérifiez sa saisie.';

  /// [value], sans ses espaces autour, a la forme d'une adresse e-mail.
  static bool isValid(String value) => _forme.hasMatch(value.trim());
}
