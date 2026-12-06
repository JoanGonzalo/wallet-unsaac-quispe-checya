import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';

/// Gobierna la sesión de Wallet UNSAAC.
///
/// Observa `authStateChanges` (sesión restaurada, acceso, cierre) y traduce las
/// intenciones del usuario en llamadas al repositorio. No conoce Firebase: se
/// prueba con un repositorio falso.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this._repository}) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLogin);
    on<AuthRegisterRequested>(_onRegister);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthPasswordResetRequested>(_onPasswordReset);
    on<AuthDisplayNameChanged>(_onDisplayNameChanged);
  }

  final AuthRepository _repository;

  /// Reto 2 (S4): mientras el cierre voluntario está en curso, el `null` que
  /// llega por el stream no se convierte en otro estado; el resultado lo
  /// emite [_onLogout] con su mensaje.
  bool _signingOut = false;

  /// Conecta el stream de sesión con `emit.forEach`: el Emitter solo es
  /// válido dentro del manejador, por eso no se guarda en un campo.
  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    await emit.forEach<AuthUser?>(
      _repository.authStateChanges(),
      onData: _stateForUser,
      onError: (_, _) =>
          const AuthUnauthenticated(message: AuthMessages.unknown),
    );
  }

  Future<void> _onLogin(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;
    emit(const AuthLoading());
    try {
      final user = await _repository.signIn(
        email: event.email,
        password: event.password,
      );
      if (emit.isDone) return;
      emit(AuthAuthenticated(user));
    } on AuthException catch (error) {
      if (emit.isDone) return;
      emit(AuthUnauthenticated(message: error.message));
    } on Exception {
      if (emit.isDone) return;
      emit(const AuthUnauthenticated(message: AuthMessages.unknown));
    }
  }

  Future<void> _onRegister(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;
    emit(const AuthLoading());
    try {
      final user = await _repository.register(
        email: event.email,
        password: event.password,
      );
      if (emit.isDone) return;
      emit(AuthAuthenticated(user));
    } on AuthException catch (error) {
      if (emit.isDone) return;
      emit(AuthUnauthenticated(message: error.message));
    } on Exception {
      if (emit.isDone) return;
      emit(const AuthUnauthenticated(message: AuthMessages.unknown));
    }
  }

  /// Si el cierre falla, el usuario sigue autenticado: mostrar el login sería
  /// mentir sobre el estado. Se restaura el estado previo con el mensaje.
  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;
    final previous = state;
    emit(const AuthLoading());
    _signingOut = true;
    try {
      await _repository.signOut();
      if (emit.isDone) return;
      // Reto 2 (S4): el cierre voluntario se anuncia con su propio mensaje.
      emit(const AuthUnauthenticated(message: AuthMessages.signedOut));
    } on AuthException catch (error) {
      _restoreAfterLogoutFailure(emit, previous, error.message);
    } on Exception {
      _restoreAfterLogoutFailure(emit, previous, AuthMessages.unknown);
    } finally {
      _signingOut = false;
    }
  }

  /// Reto 1 (S3): el resultado correcto es siempre el mismo mensaje genérico;
  /// solo se informan errores que el usuario puede corregir (formato, red).
  Future<void> _onPasswordReset(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthLoading) return;
    emit(const AuthLoading());
    try {
      await _repository.sendPasswordResetEmail(event.email);
      if (emit.isDone) return;
      emit(const AuthUnauthenticated(message: AuthMessages.passwordResetSent));
    } on AuthException catch (error) {
      if (emit.isDone) return;
      emit(AuthUnauthenticated(message: error.message));
    } on Exception {
      if (emit.isDone) return;
      emit(const AuthUnauthenticated(message: AuthMessages.unknown));
    }
  }

  /// Reto 2 (S3): no pasa por [AuthLoading] para no desmontar la billetera;
  /// emite un estado autenticado nuevo (por valor) con el usuario devuelto.
  Future<void> _onDisplayNameChanged(
    AuthDisplayNameChanged event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    if (current is! AuthAuthenticated) return;
    try {
      final updated = await _repository.updateDisplayName(event.name);
      if (emit.isDone) return;
      emit(
        AuthAuthenticated(
          updated,
          message: updated.displayName == null
              ? AuthMessages.displayNameCleared
              : AuthMessages.displayNameUpdated,
        ),
      );
    } on AuthException catch (error) {
      if (emit.isDone) return;
      emit(AuthAuthenticated(current.user, message: error.message));
    } on Exception {
      if (emit.isDone) return;
      emit(AuthAuthenticated(current.user, message: AuthMessages.unknown));
    }
  }

  /// Reto 3 (S3): traduce cada valor del stream de sesión.
  ///
  /// Un `null` mientras el estado es [AuthAuthenticated] significa que la
  /// sesión terminó sin pasar por [_onLogout] (token revocado, cuenta
  /// deshabilitada, expiración): es una expiración. Un cierre voluntario
  /// siempre pasa antes por [AuthLoading], así que no se confunde.
  AuthState _stateForUser(AuthUser? user) {
    if (user != null) return AuthAuthenticated(user);
    final current = state;
    if (_signingOut) return current;
    if (current is AuthAuthenticated) {
      return AuthUnauthenticated(
        message: AuthMessages.sessionExpired,
        sessionExpired: true,
        lastEmail: current.user.email,
      );
    }
    if (current is AuthUnauthenticated) return current;
    return const AuthUnauthenticated();
  }

  void _restoreAfterLogoutFailure(
    Emitter<AuthState> emit,
    AuthState previous,
    String message,
  ) {
    if (emit.isDone) return;
    if (previous is AuthAuthenticated) {
      emit(AuthAuthenticated(previous.user, message: message));
    } else {
      emit(AuthUnauthenticated(message: message));
    }
  }
}
