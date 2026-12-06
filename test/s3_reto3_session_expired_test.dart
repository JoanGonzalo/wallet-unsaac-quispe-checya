import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/auth_message_listener.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

import 'support/fake_auth_repository.dart';

const _expired = AuthUnauthenticated(
  message: AuthMessages.sessionExpired,
  sessionExpired: true,
  lastEmail: 'ana@unsaac.edu.pe',
);

void main() {
  group('Reto 3 (S3) · expiración de sesión', () {
    late FakeAuthRepository repository;

    setUp(() => repository = FakeAuthRepository(initialUser: testUser));

    blocTest<AuthBloc, AuthState>(
      'la sesión que termina sola se marca como expirada',
      build: () => AuthBloc(repository: repository),
      act: (bloc) async {
        bloc.add(const AuthStarted());
        await Future<void>.delayed(Duration.zero);
        repository.emit(null);
      },
      expect: () => const [
        AuthLoading(),
        AuthAuthenticated(testUser),
        _expired,
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'el cierre voluntario no se confunde con una expiración',
      build: () => AuthBloc(repository: repository),
      act: (bloc) async {
        bloc.add(const AuthStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const AuthLogoutRequested());
      },
      expect: () => const [
        AuthLoading(),
        AuthAuthenticated(testUser),
        AuthLoading(),
        AuthUnauthenticated(message: AuthMessages.signedOut),
      ],
    );

    test('el repositorio local expira la sesión tras sessionTtl', () async {
      final local = InMemoryAuthRepository(
        latency: Duration.zero,
        sessionTtl: const Duration(milliseconds: 20),
      );
      final events = <Object?>[];
      final sub = local.authStateChanges().listen(events.add);
      await local.signIn(
        email: InMemoryAuthRepository.demoEmail,
        password: InMemoryAuthRepository.demoPassword,
      );
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(events.last, isNull);
      expect(local.currentUser, isNull);
      await sub.cancel();
    });

    testWidgets(
      'la expiración vuelve al login con aviso, acción y correo precargado',
      (tester) async {
        tester.view.physicalSize = const Size(900, 2000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          WalletApp(
            firebaseStatus: const FirebaseStatus.notConfigured(),
            authRepository: repository,
            repository: InMemoryWalletRepository(latency: Duration.zero),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Saldo disponible'), findsOneWidget);

        repository.emit(null);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(LoginPage), findsOneWidget);
        expect(find.text(AuthMessages.sessionExpired), findsOneWidget);
        expect(find.text(AuthMessageListener.reloginLabel), findsOneWidget);
        final email = tester.widget<TextField>(
          find.descendant(
            of: find.byKey(LoginPage.emailKey),
            matching: find.byType(TextField),
          ),
        );
        expect(email.controller!.text, 'ana@unsaac.edu.pe');

        await tester.pumpAndSettle();
        await tester.tap(find.text(AuthMessageListener.reloginLabel));
        await tester.pumpAndSettle();
        final password = tester.widget<TextField>(
          find.descendant(
            of: find.byKey(LoginPage.passwordKey),
            matching: find.byType(TextField),
          ),
        );
        expect(password.focusNode!.hasFocus, isTrue);
      },
    );

    testWidgets('el cierre voluntario no muestra el aviso de expiración', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: repository,
          repository: InMemoryWalletRepository(latency: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Más opciones'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar sesión').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text(AuthMessages.sessionExpired), findsNothing);
      expect(find.text(AuthMessageListener.reloginLabel), findsNothing);
    });
  });
}
