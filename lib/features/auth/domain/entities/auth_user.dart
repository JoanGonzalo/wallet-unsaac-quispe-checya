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

  @override
  List<Object?> get props => [uid, email, displayName];
}
