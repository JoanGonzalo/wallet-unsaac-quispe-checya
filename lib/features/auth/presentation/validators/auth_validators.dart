/// Reglas de validación compartidas por el acceso y el registro.
///
/// Devuelven `null` si el valor es válido o el mensaje de error. Son funciones
/// puras: se prueban sin construir widgets.
abstract final class AuthValidators {
  static const int minPasswordLength = 6;

  static const String emailRequired = 'Escribe tu correo.';
  static const String emailInvalid = 'Escribe un correo válido.';
  static const String passwordRequired = 'Escribe tu contraseña.';
  static const String passwordTooShort =
      'La contraseña debe tener al menos $minPasswordLength caracteres.';
  static const String confirmMismatch = 'Las contraseñas no coinciden.';

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return emailRequired;
    if (!_email.hasMatch(text)) return emailInvalid;
    return null;
  }

  /// En el acceso basta con que no esté vacía: la regla de longitud la decide
  /// el servidor y no conviene revelar políticas en el login.
  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return passwordRequired;
    return null;
  }

  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return passwordRequired;
    if (value.length < minPasswordLength) return passwordTooShort;
    return null;
  }

  static String? confirmation(String? value, String password) {
    if (value == null || value.isEmpty) return passwordRequired;
    if (value != password) return confirmMismatch;
    return null;
  }
}
