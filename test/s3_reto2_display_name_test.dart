import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/display_name_dialog.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/user_bar.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import 'support/fake_auth_repository.dart';

void main() {
  group('Reto 2 (S3) · nombre para mostrar', () {
    test('label e inicial usan el correo cuando no hay nombre', () {
      const user = AuthUser(uid: 'u1', email: 'luis.perez@unsaac.edu.pe');
      expect(user.label, 'luis.perez');
      expect(user.initial, 'L');
      expect(testUser.initial, 'A');
    });

    blocTest<AuthBloc, AuthState>(
      'cambia el nombre sin perder el uid (estado nuevo por valor)',
      build: () =>
          AuthBloc(repository: FakeAuthRepository(initialUser: testUser)),
      seed: () => const AuthAuthenticated(testUser),
      act: (bloc) => bloc.add(const AuthDisplayNameChanged('  Ana Quispe ')),
      expect: () => const [
        AuthAuthenticated(
          AuthUser(
            uid: 'uid-123',
            email: 'ana@unsaac.edu.pe',
            displayName: 'Ana Quispe',
          ),
          message: AuthMessages.displayNameUpdated,
        ),
      ],
      verify: (bloc) {
        final user = (bloc.state as AuthAuthenticated).user;
        expect(user.uid, testUser.uid);
        expect(user, isNot(testUser));
      },
    );

    blocTest<AuthBloc, AuthState>(
      'un nombre vacío borra el nombre y se vuelve a mostrar el correo',
      build: () =>
          AuthBloc(repository: FakeAuthRepository(initialUser: testUser)),
      seed: () => const AuthAuthenticated(testUser),
      act: (bloc) => bloc.add(const AuthDisplayNameChanged('   ')),
      expect: () => const [
        AuthAuthenticated(
          AuthUser(uid: 'uid-123', email: 'ana@unsaac.edu.pe'),
          message: AuthMessages.displayNameCleared,
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'sin sesión el evento se ignora',
      build: () => AuthBloc(repository: FakeAuthRepository()),
      seed: () => const AuthUnauthenticated(),
      act: (bloc) => bloc.add(const AuthDisplayNameChanged('Ana')),
      expect: () => const <AuthState>[],
    );

    testWidgets('la barra muestra el nombre nuevo y su inicial', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: FakeAuthRepository(initialUser: testUser),
          repository: InMemoryWalletRepository(latency: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.widget<Text>(find.byKey(UserBar.nameKey)).data, 'Ana');

      await tester.tap(find.byTooltip('Más opciones'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(WalletHomePage.editNameMenuLabel));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(DisplayNameDialog.fieldKey), 'Rosa');
      await tester.tap(find.text(DisplayNameDialog.saveLabel));
      await tester.pumpAndSettle();

      expect(tester.widget<Text>(find.byKey(UserBar.nameKey)).data, 'Rosa');
      expect(
        find.descendant(
          of: find.byKey(UserBar.avatarKey),
          matching: find.text('R'),
        ),
        findsOneWidget,
      );
      expect(find.text(AuthMessages.displayNameUpdated), findsOneWidget);
    });
  });
}
