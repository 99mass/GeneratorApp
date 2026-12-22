import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:__app___app/src/config/version_app.dart';

void main() {
  group('la version de l’app', () {
    test('celle du pubspec, sans le numéro de build', () {
      // `flutter test` se lance depuis le dossier de l'app.
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final version = RegExp(
        r'^version:\s*([^\s+]+)',
        multiLine: true,
      ).firstMatch(pubspec)?.group(1);

      expect(version, isNotNull);
      expect(versionPubspec, version);
    });

    test('celle du build (--dart-define), sinon celle du pubspec', () {
      const duBuild = String.fromEnvironment('__APP___VERSION');

      expect(versionApp, duBuild.isEmpty ? versionPubspec : duBuild);
    });

    test('le User-Agent : __App__/<version> (système)', () {
      expect(
        userAgentApp(systeme: 'android', versionSysteme: '14', version: '1.2.3'),
        '__App__/1.2.3 (android 14)',
      );
      expect(
        userAgentApp(systeme: 'ios', versionSysteme: '18.1'),
        '__App__/$versionApp (ios 18.1)',
      );
    });
  });
}
