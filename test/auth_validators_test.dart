import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/presentation/validators/auth_validators.dart';

void main() {
  group('AuthValidators', () {
    test('correo vacío o mal formado', () {
      expect(AuthValidators.email(''), AuthValidators.emailRequired);
      expect(AuthValidators.email('ana'), AuthValidators.emailInvalid);
      expect(AuthValidators.email('ana@unsaac'), AuthValidators.emailInvalid);
      expect(AuthValidators.email(' ana@unsaac.edu.pe '), isNull);
    });

    test('contraseña del acceso solo exige no estar vacía', () {
      expect(AuthValidators.loginPassword(''), AuthValidators.passwordRequired);
      expect(AuthValidators.loginPassword('1'), isNull);
    });

    test('contraseña nueva exige 6 caracteres', () {
      expect(
        AuthValidators.newPassword('12345'),
        AuthValidators.passwordTooShort,
      );
      expect(AuthValidators.newPassword('123456'), isNull);
    });

    test('la confirmación debe coincidir', () {
      expect(
        AuthValidators.confirmation('abcdef', 'abcdeg'),
        AuthValidators.confirmMismatch,
      );
      expect(AuthValidators.confirmation('abcdef', 'abcdef'), isNull);
    });
  });
}
