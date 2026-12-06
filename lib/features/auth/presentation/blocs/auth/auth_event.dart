import 'package:equatable/equatable.dart';

/// Intenciones del flujo de autenticación.
///
/// Los eventos con credenciales llevan correo y contraseña solo hasta el bloc;
/// la contraseña nunca se guarda en el estado ni se imprime en `toString`.
sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

/// La app arrancó: empezar a observar la sesión.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// El usuario envió el formulario de acceso.
final class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];

  @override
  String toString() => 'AuthLoginRequested($email, ******)';
}

/// El usuario envió el formulario de registro.
final class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];

  @override
  String toString() => 'AuthRegisterRequested($email, ******)';
}

/// Reto 1 (S3): el usuario pidió restablecer su contraseña.
final class AuthPasswordResetRequested extends AuthEvent {
  const AuthPasswordResetRequested(this.email);

  final String email;

  @override
  List<Object?> get props => [email];
}

/// Reto 2 (S3): el usuario cambió su nombre para mostrar.
final class AuthDisplayNameChanged extends AuthEvent {
  const AuthDisplayNameChanged(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

/// El usuario confirmó el cierre de sesión.
final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}
