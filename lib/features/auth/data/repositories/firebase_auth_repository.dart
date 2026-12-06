import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:wallet_unsaac/features/auth/data/mappers/firebase_auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';

/// Implementación de [AuthRepository] con Firebase Authentication.
///
/// Recibe una instancia de `FirebaseAuth` (por defecto la global) para poder
/// sustituirla. Traduce `User` a [AuthUser] y cada `FirebaseAuthException` a
/// una [AuthException] con un mensaje estable.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({fb.FirebaseAuth? auth})
    : _auth = auth ?? fb.FirebaseAuth.instance;

  final fb.FirebaseAuth _auth;

  @override
  AuthUser? get currentUser => _toAuthUser(_auth.currentUser);

  /// `userChanges` emite el usuario actual al suscribirse y cada cambio de
  /// sesión (y de perfil). Firebase restaura la sesión persistida al iniciar.
  @override
  Stream<AuthUser?> authStateChanges() => _auth.userChanges().map(_toAuthUser);

  @override
  Future<AuthUser> signIn({required String email, required String password}) {
    return _authenticate(
      () => _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );
  }

  @override
  Future<AuthUser> register({required String email, required String password}) {
    return _authenticate(
      () => _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on fb.FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (error) {
      final failure = mapFirebaseAuthException(error);
      // Un correo sin cuenta no se distingue de uno registrado.
      if (failure.reason == AuthFailureReason.invalidCredentials) return;
      throw failure;
    }
  }

  @override
  Future<AuthUser> updateDisplayName(String name) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(
        AuthFailureReason.unknown,
        AuthMessages.noSession,
      );
    }
    final trimmed = name.trim();
    try {
      await user.updateDisplayName(trimmed.isEmpty ? null : trimmed);
      await user.reload();
    } on fb.FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    }
    return _toAuthUser(_auth.currentUser ?? user)!;
  }

  Future<AuthUser> _authenticate(
    Future<fb.UserCredential> Function() action,
  ) async {
    try {
      final credential = await action();
      final user = credential.user;
      if (user == null) {
        throw const AuthException(
          AuthFailureReason.unknown,
          AuthMessages.unknown,
        );
      }
      return _toAuthUser(user)!;
    } on fb.FirebaseAuthException catch (error) {
      throw mapFirebaseAuthException(error);
    }
  }

  AuthUser? _toAuthUser(fb.User? user) {
    if (user == null) return null;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }
}
