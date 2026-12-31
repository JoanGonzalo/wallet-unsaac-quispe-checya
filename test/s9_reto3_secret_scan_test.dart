import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reto 3 (S9): verificación de higiene de secretos en código y `.gitignore`.
void main() {
  group('Reto 3 (S9) · Escaneo de secretos y .gitignore', () {
    test('.gitignore excluye credenciales de Firebase y firma Android', () {
      final ignore = File('.gitignore').readAsStringSync();
      expect(ignore, contains('android/app/google-services.json'));
      expect(ignore, contains('android/key.properties'));
      expect(ignore, contains('*.jks'));
      expect(ignore, contains('*.keystore'));
      expect(ignore, contains('serviceAccountKey.json'));
    });

    test('lib/ no contiene claves reales de API ni llaves privadas', () {
      final patterns = [
        RegExp(r'AIza[0-9A-Za-z_-]{35}'),
        RegExp(r'-----BEGIN [A-Z ]*PRIVATE KEY-----'),
        RegExp(r'ghp_[0-9A-Za-z]{36}'),
        RegExp(r'AKIA[0-9A-Z]{16}'),
      ];
      final dartFiles = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));

      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        for (final rx in patterns) {
          expect(
            rx.hasMatch(content),
            isFalse,
            reason: 'Posible secreto detectado en ${file.path}',
          );
        }
      }
    });
  });
}
