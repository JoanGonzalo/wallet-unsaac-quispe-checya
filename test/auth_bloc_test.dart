import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';

import 'support/fake_auth_repository.dart';

const _badCredentials = AuthException(
  AuthFailureReason.invalidCredentials,
  AuthMessages.invalidCredentials,
);

void main() {
  group('AuthBloc', () {
    test('inicia en AuthInitial', () {
      final bloc = AuthBloc(repository: FakeAuthRepository());
      expect(bloc.state, const AuthInitial());
      bloc.close();
    });

    blocTest<AuthBloc, AuthState>(
      'restaura la sesión persistida al iniciar',
      build: () =>
          AuthBloc(repository: FakeAuthRepository(initialUser: testUser)),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => const [AuthLoading(), AuthAuthenticated(testUser)],
    );

    blocTest<AuthBloc, AuthState>(
      'sin sesión emite no autenticado',
      build: () => AuthBloc(repository: FakeAuthRepository()),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => const [AuthLoading(), AuthUnauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'acceso correcto emite [cargando, autenticado]',
      build: () => AuthBloc(repository: FakeAuthRepository()),
      act: (bloc) => bloc.add(
        const AuthLoginRequested(email: 'ana@unsaac.edu.pe', password: 'x1'),
      ),
      expect: () => const [
        AuthLoading(),
        AuthAuthenticated(AuthUser(uid: 'uid-123', email: 'ana@unsaac.edu.pe')),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'acceso incorrecto emite el mensaje genérico',
      build: () => AuthBloc(
        repository: FakeAuthRepository(signInError: _badCredentials),
      ),
      act: (bloc) => bloc.add(
        const AuthLoginRequested(email: 'ana@unsaac.edu.pe', password: 'mal'),
      ),
      expect: () => const [
        AuthLoading(),
        AuthUnauthenticated(message: AuthMessages.invalidCredentials),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'registro correcto autentica la cuenta nueva',
      build: () => AuthBloc(repository: FakeAuthRepository()),
      act: (bloc) => bloc.add(
        const AuthRegisterRequested(
          email: 'nuevo@unsaac.edu.pe',
          password: '123456',
        ),
      ),
      expect: () => const [
        AuthLoading(),
        AuthAuthenticated(
          AuthUser(uid: 'uid-new', email: 'nuevo@unsaac.edu.pe'),
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'registro con correo existente muestra el motivo',
      build: () => AuthBloc(
        repository: FakeAuthRepository(
          registerError: const AuthException(
            AuthFailureReason.emailAlreadyInUse,
            AuthMessages.emailAlreadyInUse,
          ),
        ),
      ),
      act: (bloc) => bloc.add(
        const AuthRegisterRequested(
          email: 'ana@unsaac.edu.pe',
          password: '123456',
        ),
      ),
      expect: () => const [
        AuthLoading(),
        AuthUnauthenticated(message: AuthMessages.emailAlreadyInUse),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'cierre de sesión vuelve a no autenticado',
      build: () =>
          AuthBloc(repository: FakeAuthRepository(initialUser: testUser)),
      seed: () => const AuthAuthenticated(testUser),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => const [
        AuthLoading(),
        AuthUnauthenticated(message: AuthMessages.signedOut),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'si el cierre falla conserva el usuario y muestra el mensaje',
      build: () => AuthBloc(
        repository: FakeAuthRepository(
          initialUser: testUser,
          signOutError: const AuthException(
            AuthFailureReason.network,
            AuthMessages.network,
          ),
        ),
      ),
      seed: () => const AuthAuthenticated(testUser),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => const [
        AuthLoading(),
        AuthAuthenticated(testUser, message: AuthMessages.network),
      ],
    );

    test('la igualdad de estados distingue el mensaje', () {
      expect(
        const AuthUnauthenticated(message: 'a'),
        const AuthUnauthenticated(message: 'a'),
      );
      expect(
        const AuthUnauthenticated(message: 'a'),
        isNot(const AuthUnauthenticated()),
      );
    });

    test('toString del evento no expone la contraseña', () {
      const event = AuthLoginRequested(email: 'a@b.pe', password: 'secreta');
      expect(event.toString(), isNot(contains('secreta')));
    });
  });
}
