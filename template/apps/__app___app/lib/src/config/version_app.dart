/// La version de `pubspec.yaml` (`version:`, sans le numéro de build).
///
/// Un test (`version_app_test.dart`) la compare au pubspec : changer l'une
/// sans l'autre fait échouer la CI.
const String versionPubspec = '0.1.0';

/// La version passée au build (vide sans elle) :
/// `--dart-define=__APP___VERSION=<version>`.
const String _versionDuBuild = String.fromEnvironment('__APP___VERSION');

/// La version de l'app, annoncée à l'API dans le `User-Agent` : celle du
/// build, sinon celle du pubspec ([versionPubspec]).
const String versionApp = _versionDuBuild == ''
    ? versionPubspec
    : _versionDuBuild;

/// Le `User-Agent` de l'app : le nom, la [version], puis le [systeme] et
/// sa [versionSysteme]. Par exemple :
/// `__App__/0.1.0 (android 14)`.
String userAgentApp({
  required String systeme,
  required String versionSysteme,
  String version = versionApp,
}) => '__App__/$version ($systeme $versionSysteme)';
