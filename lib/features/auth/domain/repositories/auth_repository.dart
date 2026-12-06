import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';

/// Contrato de autenticación.
///
/// La presentación y el dominio dependen de esta abstracción. La implementación
/// con Firebase vive en `data/`; el modo local usa una implementación en
/// memoria con las mismas reglas.
abstract interface class AuthRepository {
  /// Usuario actual, o `null` si no hay sesión.
  AuthUser? get currentUser;

  /// Emite el estado actual y luego cada cambio de sesión.
  Stream<AuthUser?> authStateChanges();

  /// Inicia sesión con correo y contraseña.
  Future<AuthUser> signIn({required String email, required String password});

  /// Registra una cuenta nueva con correo y contraseña.
  Future<AuthUser> register({required String email, required String password});

  /// Cierra la sesión actual.
  Future<void> signOut();

  /// Reto 1 (S3): envía un enlace para restablecer la contraseña.
  ///
  /// No debe revelar si el correo está registrado: la implementación trata
  /// «usuario no encontrado» como éxito.
  Future<void> sendPasswordResetEmail(String email);

  /// Reto 2 (S3): cambia el nombre para mostrar del usuario actual y devuelve
  /// el usuario actualizado. Un nombre vacío (tras `trim`) borra el nombre:
  /// la interfaz vuelve a mostrar la parte local del correo.
  Future<AuthUser> updateDisplayName(String name);
}
