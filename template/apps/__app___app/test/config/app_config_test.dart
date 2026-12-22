import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:__app___app/src/config/app_config.dart';

void main() {
  group('AppConfig.parse', () {
    test('accepte la production en https', () {
      final config = AppConfig.parse(
        environment: 'prod',
        apiBaseUrl: 'https://api.exemple.dev',
      );

      expect(config.environment, AppEnvironment.prod);
      expect(config.apiBaseUrl, Uri.parse('https://api.exemple.dev'));
    });

    test('accepte http en dev, pour un serveur local', () {
      final config = AppConfig.parse(
        environment: 'dev',
        apiBaseUrl: 'http://10.0.2.2:8000',
      );

      expect(config.apiBaseUrl.port, 8000);
    });

    test('refuse http hors dev', () {
      expect(
        () => AppConfig.parse(
          environment: 'staging',
          apiBaseUrl: 'http://api.exemple.dev',
        ),
        throwsFormatException,
      );
    });

    test('refuse un environnement inconnu ou absent', () {
      for (final environment in ['', 'production', 'DEV']) {
        expect(
          () => AppConfig.parse(
            environment: environment,
            apiBaseUrl: 'https://api.exemple.dev',
          ),
          throwsFormatException,
          reason: environment,
        );
      }
    });

    test('refuse une URL relative ou vide', () {
      for (final url in ['', '/api', 'api.exemple.dev']) {
        expect(
          () => AppConfig.parse(environment: 'dev', apiBaseUrl: url),
          throwsFormatException,
          reason: url,
        );
      }
    });
  });

  test('fromEnv lit APP_ENV et API_BASE_URL', () {
    final config = AppConfig.fromEnv({
      'APP_ENV': 'staging',
      'API_BASE_URL': 'https://api-test.exemple.dev',
    });

    expect(config.environment, AppEnvironment.staging);
    expect(() => AppConfig.fromEnv({}), throwsFormatException);
  });

  test('load valide le .env chargé', () async {
    final fichier = DotEnv()
      ..loadFromString(
        envString: 'APP_ENV=dev\nAPI_BASE_URL=https://api-dev.exemple.dev',
      );

    final config = await AppConfig.load(_DejaCharge(fichier));

    expect(config.environment, AppEnvironment.dev);
  });
}

/// Un `.env` déjà chargé en mémoire : `load` ne lit aucun fichier.
final class _DejaCharge extends DotEnv {
  new(this._source);

  final DotEnv _source;

  @override
  Future<void> load({
    String fileName = '.env',
    List<String> overrideWithFiles = const [],
    Map<String, String> mergeWith = const {},
    bool isOptional = false,
    Parser parser = const Parser(),
  }) async {}

  @override
  Map<String, String> get env => _source.env;
}
