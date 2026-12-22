import 'package:equatable/equatable.dart';

/// Utilisateur authentifié.
final class User extends Equatable {
  /// Crée un utilisateur.
  const new({required this.id, required this.email, this.displayName});

  /// Identifiant unique.
  final String id;

  /// Adresse e-mail.
  final String email;

  /// Nom affiché, s'il est renseigné.
  final String? displayName;

  /// Le nom à afficher : [displayName], sinon l'[email].
  String get label => displayName ?? email;

  @override
  List<Object?> get props => [id, email, displayName];
}
