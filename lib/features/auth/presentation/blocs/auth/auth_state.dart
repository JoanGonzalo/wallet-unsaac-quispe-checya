import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';

/// Estados de la sesión. Jerarquía sellada: la interfaz decide con un
/// `switch` exhaustivo.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

/// Antes de saber si hay sesión.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Operación en curso (restaurar sesión, acceder, registrar o cerrar).
final class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Hay sesión. [message] informa un problema que no cambió la sesión (por
/// ejemplo, un cierre de sesión que falló).
final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user, {this.message});

  final AuthUser user;
  final String? message;

  @override
  List<Object?> get props => [user, message];
}

/// No hay sesión. [message] es el último error, si lo hubo. Dos estados con y
/// sin mensaje son distintos: así el SnackBar se muestra una vez por fallo.
///
/// Reto 3 (S3): [sessionExpired] distingue una expiración (la sesión terminó
/// sin que el usuario la cerrara) de un cierre voluntario. [lastEmail] permite
/// precargar el correo para volver a entrar.
final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({
    this.message,
    this.sessionExpired = false,
    this.lastEmail,
  });

  final String? message;
  final bool sessionExpired;
  final String? lastEmail;

  @override
  List<Object?> get props => [message, sessionExpired, lastEmail];
}
