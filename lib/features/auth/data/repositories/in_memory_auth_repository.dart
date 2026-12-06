import 'dart:async';

import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';

/// Modo local de demostración: permite usar la app sin Firebase.
///
/// Mantiene una cuenta de demostración y un `StreamController` para los cambios
/// de sesión. No guarda nada en disco y **no debe usarse en producción**: las
/// contraseñas viven en memoria solo por ser un ejemplo académico; en un
/// producto real la contraseña nunca se almacena en el cliente.
class InMemoryAuthRepository implements AuthRepository {
  InMemoryAuthRepository({
    this.latency = const Duration(milliseconds: 600),
    bool signedIn = false,
    this.sessionTtl,
  }) {
    if (signedIn) _current = demoUser;
  }

  static const String demoEmail = 'estudiante@unsaac.edu.pe';
  static const String demoPassword = 'wallet123';
  static const AuthUser demoUser = AuthUser(
    uid: 'demo-uid-001',
    email: demoEmail,
    displayName: 'Estudiante UNSAAC',
  );

  final Duration latency;

  /// Reto 3 (S3), solo demostración: si se define, la sesión "expira" tras
  /// este tiempo (emite `null` sin pasar por `signOut`), como cuando Firebase
  /// revoca un token.
  final Duration? sessionTtl;
  Timer? _expiry;
  final _controller = StreamController<AuthUser?>.broadcast();

  /// Cuentas registradas: correo normalizado → (usuario, contraseña).
  final Map<String, ({AuthUser user, String password})> _accounts = {
    demoEmail: (user: demoUser, password: demoPassword),
  };

  AuthUser? _current;
  int _nextId = 2;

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
    await _wait();
    final account = _accounts[_normalize(email)];
    if (account == null || account.password != password) {
      throw const AuthException(
        AuthFailureReason.invalidCredentials,
        AuthMessages.invalidCredentials,
      );
    }
    _emit(account.user);
    return account.user;
  }

  @override
  Future<AuthUser> register({
    required String email,
    required String password,
  }) async {
    await _wait();
    final key = _normalize(email);
    if (_accounts.containsKey(key)) {
      throw const AuthException(
        AuthFailureReason.emailAlreadyInUse,
        AuthMessages.emailAlreadyInUse,
      );
    }
    if (password.length < 6) {
      throw const AuthException(
        AuthFailureReason.weakPassword,
        AuthMessages.weakPassword,
      );
    }
    final user = AuthUser(
      uid: 'local-uid-${(_nextId++).toString().padLeft(3, '0')}',
      email: key,
    );
    _accounts[key] = (user: user, password: password);
    _emit(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    await _wait();
    _emit(null);
  }

  /// Correos a los que se "envió" un enlace (solo para la demostración).
  final List<String> resetRequests = [];

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _wait();
    // Se registra la solicitud exista o no la cuenta: la respuesta es igual.
    resetRequests.add(_normalize(email));
  }

  @override
  Future<AuthUser> updateDisplayName(String name) async {
    await _wait();
    final current = _current;
    if (current == null) {
      throw const AuthException(
        AuthFailureReason.unknown,
        AuthMessages.noSession,
      );
    }
    final trimmed = name.trim();
    final updated = trimmed.isEmpty
        ? current.copyWith(clearName: true)
        : current.copyWith(displayName: trimmed);
    final key = _normalize(current.email);
    final account = _accounts[key];
    if (account != null) {
      _accounts[key] = (user: updated, password: account.password);
    }
    _emit(updated);
    return updated;
  }

  void _emit(AuthUser? user) {
    _expiry?.cancel();
    final ttl = sessionTtl;
    if (user != null && ttl != null) {
      _expiry = Timer(ttl, () {
        _current = null;
        _controller.add(null);
      });
    }
    _current = user;
    _controller.add(user);
  }

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  static String _normalize(String email) => email.trim().toLowerCase();
}
