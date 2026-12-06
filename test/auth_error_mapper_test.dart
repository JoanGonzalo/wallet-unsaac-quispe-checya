import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/data/mappers/firebase_auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';

void main() {
  group('mapFirebaseAuthException', () {
    test('user-not-found y wrong-password comparten el mensaje genérico', () {
      for (final code in [
        'user-not-found',
        'wrong-password',
        'invalid-credential',
      ]) {
        final error = mapFirebaseAuthException(
          FirebaseAuthException(code: code),
        );
        expect(error.reason, AuthFailureReason.invalidCredentials);
        expect(error.message, AuthMessages.invalidCredentials);
      }
    });

    test('traduce los códigos frecuentes', () {
      expect(
        mapFirebaseAuthCode('email-already-in-use').reason,
        AuthFailureReason.emailAlreadyInUse,
      );
      expect(
        mapFirebaseAuthCode('weak-password').reason,
        AuthFailureReason.weakPassword,
      );
      expect(
        mapFirebaseAuthCode('operation-not-allowed').reason,
        AuthFailureReason.operationNotAllowed,
      );
      expect(
        mapFirebaseAuthCode('network-request-failed').reason,
        AuthFailureReason.network,
      );
      expect(
        mapFirebaseAuthCode('too-many-requests').reason,
        AuthFailureReason.tooManyRequests,
      );
    });

    test('el prefijo auth/ no se reconoce (el SDK no lo usa)', () {
      expect(
        mapFirebaseAuthCode('auth/wrong-password').reason,
        AuthFailureReason.unknown,
      );
    });

    test('un código desconocido no filtra detalles internos', () {
      final error = mapFirebaseAuthCode('internal-error-xyz');
      expect(error.message, AuthMessages.unknown);
    });
  });
}
