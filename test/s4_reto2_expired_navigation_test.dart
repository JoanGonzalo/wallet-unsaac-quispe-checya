import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/profile_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/auth_message_listener.dart';

import 'support/fake_auth_repository.dart';
import 'support/router_harness.dart';

/// Reto 2 (S4): la sesión expira mientras el usuario está en /profile.
void main() {
  group('Reto 2 (S4) · sesión expirada y navegación', () {
    testWidgets('en /profile, una expiración lleva a /login con aviso', (
      tester,
    ) async {
      final auth = FakeAuthRepository(initialUser: testUser);
      await pumpRouterApp(tester, auth, initialLocation: AppRoutes.profile);
      expect(find.byType(ProfilePage), findsOneWidget);

      auth.emit(null); // authStateChanges emite null sin signOut
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      final location = Uri.parse(locationOf(tester));
      expect(location.path, AppRoutes.login);
      expect(location.queryParameters[AppRoutes.fromParam], AppRoutes.profile);
      expect(find.text(AuthMessages.sessionExpired), findsOneWidget);
      expect(find.text(AuthMessageListener.reloginLabel), findsOneWidget);

      // Al volver a entrar se recupera la pestaña donde estaba.
      await tester.enterText(find.byKey(LoginPage.passwordKey).first, 'clave1');
      await tester.tap(find.byKey(LoginPage.submitKey));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('el cierre voluntario desde /profile no se anuncia como '
        'expiración', (tester) async {
      final auth = FakeAuthRepository(initialUser: testUser);
      await pumpRouterApp(tester, auth, initialLocation: AppRoutes.profile);

      await tester.tap(find.byKey(ProfilePage.logoutKey));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, ProfilePage.logoutLabel),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text(AuthMessages.signedOut), findsOneWidget);
      // El cierre voluntario no recuerda /profile para la próxima cuenta.
      expect(locationOf(tester), AppRoutes.login);
      expect(find.text(AuthMessages.sessionExpired), findsNothing);
      expect(find.text(AuthMessageListener.reloginLabel), findsNothing);
    });
  });
}
