import 'package:equatable/equatable.dart';
import 'package:__app___auth_domain/__app___auth_domain.dart';

/// Un utilisateur tel que le renvoie l'API (`GET /auth/me`).
///
/// Écrit à la main, sans génération de code : le mapping reste lisible et
/// testé.
final class UserDto extends Equatable {
  /// Crée un DTO.
  const new({required this.id, required this.email, this.displayName});

  /// Construit le DTO depuis le JSON de l'API.
  ///
  /// Le nom affiché est `display_name`, sinon le prénom et le nom. Lève une
  /// [FormatException] sans identifiant ni e-mail.
  factory fromJson(Map<String, dynamic> json) {
    if (json case {'id': final Object id, 'email': final String email}) {
      return UserDto(id: '$id', email: email, displayName: _nomAffiche(json));
    }
    throw FormatException('UserDto invalide', json);
  }

  /// Identifiant.
  final String id;

  /// E-mail.
  final String email;

  /// Nom affiché.
  final String? displayName;

  static String? _nomAffiche(Map<String, dynamic> json) {
    if (json['display_name'] case final String nom when nom.trim().isNotEmpty) {
      return nom.trim();
    }
    final complet = [json['first_name'], json['last_name']]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    return complet.isEmpty ? null : complet;
  }

  /// Sérialise en JSON.
  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'display_name': ?displayName,
  };

  /// Convertit en entité du domain.
  User toDomain() => User(id: id, email: email, displayName: displayName);

  @override
  List<Object?> get props => [id, email, displayName];
}
