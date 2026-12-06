/// Motivos de fallo que la app distingue. Los códigos del SDK se traducen a
/// estos valores en la capa de datos.
enum AuthFailureReason {
  invalidEmail,
  invalidCredentials,
  userDisabled,
  emailAlreadyInUse,
  weakPassword,
  operationNotAllowed,
  tooManyRequests,
  network,
  unknown,
}

/// Excepción de dominio: lleva el motivo y un mensaje estable para el usuario.
class AuthException implements Exception {
  const AuthException(this.reason, this.message);

  final AuthFailureReason reason;
  final String message;

  @override
  String toString() => 'AuthException(${reason.name}): $message';
}

/// Mensajes estables que la interfaz muestra tal cual.
///
/// `user-not-found` y `wrong-password` comparten [invalidCredentials] a
/// propósito: un mensaje distinto permitiría enumerar cuentas (OWASP).
abstract final class AuthMessages {
  static const String invalidEmail = 'El correo no tiene un formato válido.';
  static const String invalidCredentials = 'Correo o contraseña incorrectos.';
  static const String userDisabled =
      'Esta cuenta está deshabilitada. Contacta al administrador.';
  static const String emailAlreadyInUse =
      'Ya existe una cuenta con este correo.';
  static const String weakPassword =
      'La contraseña es demasiado débil. Usa al menos 6 caracteres.';
  static const String operationNotAllowed =
      'El acceso con correo y contraseña no está habilitado en Firebase.';
  static const String tooManyRequests =
      'Demasiados intentos. Espera unos minutos y vuelve a intentarlo.';
  static const String network =
      'No se pudo conectar. Revisa tu conexión a Internet.';

  /// Reto 1 (S3): mismo texto exista o no la cuenta.
  static const String passwordResetSent =
      'Si el correo está registrado, recibirás un enlace para restablecer '
      'tu contraseña.';

  /// Reto 2 (S3).
  static const String displayNameUpdated = 'Nombre actualizado.';
  static const String displayNameCleared =
      'Nombre eliminado. Se mostrará tu correo.';
  static const String noSession = 'No hay una sesión activa.';

  /// Reto 2 (S4): cierre voluntario, distinto de una expiración.
  static const String signedOut = 'Cerraste sesión correctamente.';

  /// Reto 3 (S3): la sesión terminó sin que el usuario la cerrara.
  static const String sessionExpired =
      'Tu sesión expiró. Vuelve a iniciar sesión para continuar.';
  static const String unknown =
      'Ocurrió un error inesperado. Inténtalo de nuevo.';

  static String forReason(AuthFailureReason reason) => switch (reason) {
    AuthFailureReason.invalidEmail => invalidEmail,
    AuthFailureReason.invalidCredentials => invalidCredentials,
    AuthFailureReason.userDisabled => userDisabled,
    AuthFailureReason.emailAlreadyInUse => emailAlreadyInUse,
    AuthFailureReason.weakPassword => weakPassword,
    AuthFailureReason.operationNotAllowed => operationNotAllowed,
    AuthFailureReason.tooManyRequests => tooManyRequests,
    AuthFailureReason.network => network,
    AuthFailureReason.unknown => unknown,
  };
}
