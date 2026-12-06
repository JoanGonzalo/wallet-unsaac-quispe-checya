import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/data/mappers/firebase_auth_error_mapper.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/password_reset_dialog.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

import 'support/fake_auth_repository.dart';

void main() {
  group('Reto 1 (S3) · recuperación de contraseña', () {
    late FakeAuthRepository repository;

    setUp(() => repository = FakeAuthRepository());

    blocTest<AuthBloc, AuthState>(
      'caso correcto: mensaje genérico, sin revelar si el correo existe',
      build: () => AuthBloc(repository: repository),
      act: (bloc) =>
          bloc.add(const AuthPasswordResetRequested('nadie@unsaac.edu.pe')),
      expect: () => const [
        AuthLoading(),
        AuthUnauthenticated(message: AuthMessages.passwordResetSent),
      ],
      verify: (_) => expect(repository.resetRequests, ['nadie@unsaac.edu.pe']),
    );

    blocTest<AuthBloc, AuthState>(
      'error: un fallo de red se informa con su mensaje estable',
      build: () {
        repository.resetError = const AuthException(
          AuthFailureReason.network,
          AuthMessages.network,
        );
        return AuthBloc(repository: repository);
      },
      act: (bloc) =>
          bloc.add(const AuthPasswordResetRequested('ana@unsaac.edu.pe')),
      expect: () => const [
        AuthLoading(),
        AuthUnauthenticated(message: AuthMessages.network),
      ],
    );

    test(
      'user-not-found se traduce como credenciales inválidas (se oculta)',
      () {
        expect(
          mapFirebaseAuthCode('user-not-found').reason,
          AuthFailureReason.invalidCredentials,
        );
      },
    );

    testWidgets('el enlace abre el diálogo y muestra el mensaje genérico', (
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

      await tester.enterText(
        find.byKey(LoginPage.emailKey).first,
        'ana@unsaac.edu.pe',
      );
      await tester.tap(find.text(LoginPage.forgotLabel));
      await tester.pumpAndSettle();

      final field = tester.widget<TextFormField>(
        find.byKey(PasswordResetDialog.emailKey),
      );
      expect(field.controller!.text, 'ana@unsaac.edu.pe');

      await tester.tap(find.text(PasswordResetDialog.sendLabel));
      await tester.pumpAndSettle();

      expect(find.text(AuthMessages.passwordResetSent), findsOneWidget);
      expect(repository.resetRequests, ['ana@unsaac.edu.pe']);
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });
}
