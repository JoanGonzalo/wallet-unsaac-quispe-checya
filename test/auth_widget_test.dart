import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/register_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/validators/auth_validators.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';

import 'support/fake_auth_repository.dart';

Future<void> _pump(WidgetTester tester, FakeAuthRepository auth) async {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    WalletApp(
      firebaseStatus: const FirebaseStatus.notConfigured(),
      authRepository: auth,
      repository: InMemoryWalletRepository(latency: Duration.zero),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin sesión el gate muestra el acceso', (tester) async {
    await _pump(tester, FakeAuthRepository());
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('el formulario vacío muestra los errores', (tester) async {
    await _pump(tester, FakeAuthRepository());
    await tester.tap(find.byKey(LoginPage.submitKey));
    await tester.pumpAndSettle();
    expect(find.text(AuthValidators.emailRequired), findsOneWidget);
    expect(find.text(AuthValidators.passwordRequired), findsOneWidget);
  });

  testWidgets('un acceso correcto abre la billetera', (tester) async {
    await _pump(tester, FakeAuthRepository());
    await tester.enterText(
      find.byKey(LoginPage.emailKey).first,
      'ana@unsaac.edu.pe',
    );
    await tester.enterText(find.byKey(LoginPage.passwordKey).first, 'clave123');
    await tester.tap(find.byKey(LoginPage.submitKey));
    await tester.pumpAndSettle();
    expect(find.text('Saldo disponible'), findsOneWidget);
  });

  testWidgets('un fallo de acceso muestra el mensaje y no entra', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeAuthRepository(
        signInError: const AuthException(
          AuthFailureReason.invalidCredentials,
          AuthMessages.invalidCredentials,
        ),
      ),
    );
    await tester.enterText(
      find.byKey(LoginPage.emailKey).first,
      'ana@unsaac.edu.pe',
    );
    await tester.enterText(find.byKey(LoginPage.passwordKey).first, 'mala');
    await tester.tap(find.byKey(LoginPage.submitKey));
    await tester.pumpAndSettle();
    expect(find.text(AuthMessages.invalidCredentials), findsOneWidget);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('el registro exige la confirmación y luego entra', (
    tester,
  ) async {
    await _pump(tester, FakeAuthRepository());
    await tester.tap(find.textContaining(LoginPage.registerLabel));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterPage), findsOneWidget);

    await tester.enterText(
      find.byKey(RegisterPage.emailKey).first,
      'nuevo@unsaac.edu.pe',
    );
    await tester.enterText(
      find.byKey(RegisterPage.passwordKey).first,
      '123456',
    );
    await tester.enterText(find.byKey(RegisterPage.confirmKey).first, '654321');
    await tester.ensureVisible(find.byKey(RegisterPage.submitKey));
    await tester.tap(find.byKey(RegisterPage.submitKey));
    await tester.pumpAndSettle();
    expect(find.text(AuthValidators.confirmMismatch), findsOneWidget);

    await tester.enterText(find.byKey(RegisterPage.confirmKey).first, '123456');
    await tester.tap(find.byKey(RegisterPage.submitKey));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterPage), findsNothing);
    expect(find.text('Saldo disponible'), findsOneWidget);
  });

  testWidgets('cerrar sesión desde el menú vuelve al acceso', (tester) async {
    await _pump(tester, FakeAuthRepository(initialUser: testUser));
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });
}
