import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reto 1 (S9): verificación estática complementaria a la suite automatizada
/// contra Firebase Emulator (`tool/verify_firestore_rules.py`).
void main() {
  group('Reto 1 (S9) · Contrato de seguridad en firestore.rules', () {
    late String rules;

    setUpAll(() {
      rules = File('firestore.rules').readAsStringSync();
    });

    test('usa rules_version 2 y cierra todo por defecto', () {
      expect(rules, contains("rules_version = '2';"));
      expect(rules, contains('match /{document=**}'));
      expect(rules, contains('allow read, write: if false;'));
      expect(rules, isNot(contains('allow read, write: if true;')));
    });

    test('exige aislamiento por uid del propietario', () {
      expect(rules, contains('request.auth != null && request.auth.uid == uid'));
      expect(rules, contains('match /users/{uid}/transactions/{txId}'));
      expect(rules, contains('allow read: if isOwner(uid);'));
    });

    test('valida campos obligatorios, monto positivo, tipo y auditoría', () {
      expect(rules, contains('data.amount is number && data.amount > 0'));
      expect(rules, contains("data.type in ['income', 'expense']"));
      expect(rules, contains('hasCreationAudit(request.resource.data)'));
      expect(
        rules,
        contains('keepsAudit(request.resource.data, resource.data)'),
      );
    });
  });
}
