import 'package:equatable/equatable.dart';

/// Identidad mínima del usuario autenticado.
///
/// Es una entidad propia del dominio: no importa `firebase_auth`. La capa de
/// datos traduce el `User` del SDK a este valor, así la presentación y las
/// pruebas no dependen de Firebase.
class AuthUser extends Equatable {
  const AuthUser({required this.uid, required this.email, this.displayName});

  final String uid;
  final String email;
  final String? displayName;

  /// Reto 2 (S3): nombre visible; si no hay nombre se usa la parte local
  /// del correo.
  String get label {
    final name = displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final at = email.indexOf('@');
    return at > 0 ? email.substring(0, at) : email;
  }

  /// Inicial en mayúscula para el avatar.
  String get initial => label.isEmpty ? '?' : label[0].toUpperCase();

  /// Copia con otro nombre. El `uid` y el correo nunca cambian aquí.
  /// `displayName: null` no borra el valor; para eso se usa [clearName].
  AuthUser copyWith({String? displayName, bool clearName = false}) {
    return AuthUser(
      uid: uid,
      email: email,
      displayName: clearName ? null : (displayName ?? this.displayName),
    );
  }

  @override
  List<Object?> get props => [uid, email, displayName];
}
