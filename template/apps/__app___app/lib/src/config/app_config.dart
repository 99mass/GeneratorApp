import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environnement visé par un build.
enum AppEnvironment {
  /// Développement local.
  dev,

  /// Recette.
  staging,

  /// Production.
  prod,
}

/// Configuration publique de l'app, lue dans le fichier `.env`.
///
/// Le `.env` est une copie de `.env.example`, embarquée dans l'app : il ne
/// contient **aucun secret**, seulement l'environnement et l'URL de l'API.
final class AppConfig {
  /// Crée une configuration déjà validée.
  const new({required this.environment, required this.apiBaseUrl});

  /// Valide les variables d'un `.env`.
  factory fromEnv(Map<String, String> env) => AppConfig.parse(
    environment: env['APP_ENV'] ?? '',
    apiBaseUrl: env['API_BASE_URL'] ?? '',
  );

  /// Valide des valeurs brutes.
  ///
  /// Lève une [FormatException] explicite si une valeur manque ou est
  /// invalide : l'app ne démarre jamais avec une configuration douteuse.
  factory parse({required String environment, required String apiBaseUrl}) {
    if (environment.isEmpty) {
      throw const FormatException(
        'APP_ENV manque : copiez apps/__app___app/.env.example en .env '
        '(melos run setup le fait), puis relancez l’app.',
      );
    }
    final env = AppEnvironment.values.asNameMap()[environment];
    if (env == null) {
      final valeurs = AppEnvironment.values.map((e) => e.name).join(', ');
      throw FormatException('APP_ENV doit valoir : $valeurs.', environment);
    }
    final url = Uri.tryParse(apiBaseUrl);
    if (url == null || !url.hasAuthority || !_schemaAutorise(url, env)) {
      throw FormatException(
        'API_BASE_URL doit être une URL absolue en https '
        '(http accepté uniquement en dev).',
        apiBaseUrl,
      );
    }
    return AppConfig(environment: env, apiBaseUrl: url);
  }

  /// Lit le `.env` embarqué dans l'app, puis le valide.
  ///
  /// Absent, vide ou incomplet, il arrête l'app avec un message qui dit quoi
  /// faire : jamais de valeur supposée.
  static Future<AppConfig> load([DotEnv? fichier]) async {
    final env = fichier ?? dotenv;
    await env.load(isOptional: true);
    return AppConfig.fromEnv(env.env);
  }

  /// Environnement du build.
  final AppEnvironment environment;

  /// Racine de l'API.
  final Uri apiBaseUrl;

  static bool _schemaAutorise(Uri url, AppEnvironment env) {
    return url.scheme == 'https' ||
        (env == AppEnvironment.dev && url.scheme == 'http');
  }
}
