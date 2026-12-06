import 'dart:async';

import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';

const testUser = AuthUser(
  uid: 'uid-123',
  email: 'ana@unsaac.edu.pe',
  displayName: 'Ana',
);

/// Repositorio falso con un stream controlado y fallos configurables.
/// No inicializa Firebase.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    AuthUser? initialUser,
    this.signInError,
    this.registerError,
    this.signOutError,
    this.resetError,
  }) : _current = initialUser;

  AuthException? signInError;
  AuthException? registerError;
  AuthException? signOutError;
  AuthException? resetError;
  final List<String> resetRequests = [];

  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;

  /// Simula un cambio de sesión externo (por ejemplo, expiración).
  void emit(AuthUser? user) {
    _current = user;
    _controller.add(user);
  }

  @override
  AuthUser? get currentUser => _current;

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    if (signInError != null) throw signInError!;
    final user = AuthUser(uid: testUser.uid, email: email);
    emit(user);
    return user;
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    if (registerError != null) throw registerError!;
    final user = AuthUser(uid: 'uid-new', email: email);
    emit(user);
    return user;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (resetError != null) throw resetError!;
    resetRequests.add(email);
  }

  @override
  Future<AuthUser> updateDisplayName(String name) async {
    final current = _current!;
    final trimmed = name.trim();
    final updated = trimmed.isEmpty
        ? current.copyWith(clearName: true)
        : current.copyWith(displayName: trimmed);
    emit(updated);
    return updated;
  }

  @override
  Future<void> signOut() async {
    if (signOutError != null) throw signOutError!;
    emit(null);
  }
}

/// Sesión ya iniciada y sin latencia: para pruebas de la billetera.
AuthRepository signedInAuth() =>
    InMemoryAuthRepository(signedIn: true, latency: Duration.zero);
