import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/router/route_error_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/profile_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_detail_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import 'support/fake_auth_repository.dart';
import 'support/router_harness.dart';

void main() {
  group('Navegación con GoRouter (Sesión 4)', () {
    testWidgets('1. sin sesión, /home redirige a /login', (tester) async {
      await pumpRouterApp(tester, FakeAuthRepository());
      expect(find.byType(LoginPage), findsOneWidget);

      await goTo(tester, AppRoutes.home);

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(WalletHomePage), findsNothing);
      expect(Uri.parse(locationOf(tester)).path, AppRoutes.login);
    });

    testWidgets('2. con sesión, /login redirige a /home', (tester) async {
      await pumpRouterApp(tester, FakeAuthRepository(initialUser: testUser));
      expect(find.byType(WalletHomePage), findsOneWidget);

      await goTo(tester, AppRoutes.login);

      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(WalletHomePage), findsOneWidget);
      expect(locationOf(tester), AppRoutes.home);
    });

    testWidgets('3. el cierre desde el perfil vuelve al login', (tester) async {
      await pumpRouterApp(tester, FakeAuthRepository(initialUser: testUser));
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text(testUser.email), findsWidgets);

      await tester.tap(find.byKey(ProfilePage.logoutKey));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, ProfilePage.logoutLabel),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(Uri.parse(locationOf(tester)).path, AppRoutes.login);
    });

    testWidgets('4. /movement/:id abre el detalle con el parámetro', (
      tester,
    ) async {
      await pumpRouterApp(tester, FakeAuthRepository(initialUser: testUser));

      await goTo(tester, AppRoutes.movementPath('tx-001'));

      expect(find.byType(MovementDetailPage), findsOneWidget);
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      expect(find.text('tx-001'), findsOneWidget);

      // Un id inexistente muestra el estado vacío con salida.
      await goTo(tester, AppRoutes.movementPath('tx-999'));
      expect(find.byKey(MovementDetailPage.notFoundKey), findsOneWidget);
    });

    testWidgets('5. una ruta inexistente muestra la página de error', (
      tester,
    ) async {
      await pumpRouterApp(tester, FakeAuthRepository(initialUser: testUser));

      await goTo(tester, '/ruta-que-no-existe');

      expect(find.byType(RouteErrorPage), findsOneWidget);
      expect(find.text(RouteErrorPage.title), findsOneWidget);

      await tester.tap(find.text(RouteErrorPage.homeLabel));
      await tester.pumpAndSettle();
      expect(find.byType(WalletHomePage), findsOneWidget);
    });
  });
}
