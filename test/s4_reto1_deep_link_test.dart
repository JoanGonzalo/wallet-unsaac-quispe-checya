import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_detail_page.dart';

import 'support/fake_auth_repository.dart';
import 'support/router_harness.dart';

/// Reto 1 (S4): `wallet://unsaac/movement/tx-001` llega a GoRouter como
/// la ubicación inicial `/movement/tx-001`.
void main() {
  group('Reto 1 (S4) · enlace profundo a un movimiento', () {
    final link = AppRoutes.movementPath('tx-001');

    testWidgets('con sesión, el enlace abre el detalle', (tester) async {
      await pumpRouterApp(
        tester,
        FakeAuthRepository(initialUser: testUser),
        initialLocation: link,
      );

      expect(find.byType(MovementDetailPage), findsOneWidget);
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
      expect(locationOf(tester), link);
    });

    testWidgets('sin sesión pide acceso y luego abre el detalle pedido', (
      tester,
    ) async {
      await pumpRouterApp(tester, FakeAuthRepository(), initialLocation: link);

      expect(find.byType(LoginPage), findsOneWidget);
      final location = Uri.parse(locationOf(tester));
      expect(location.path, AppRoutes.login);
      expect(location.queryParameters[AppRoutes.fromParam], link);

      await tester.enterText(
        find.byKey(LoginPage.emailKey).first,
        'ana@unsaac.edu.pe',
      );
      await tester.enterText(find.byKey(LoginPage.passwordKey).first, 'clave1');
      await tester.tap(find.byKey(LoginPage.submitKey));
      await tester.pumpAndSettle();

      expect(find.byType(MovementDetailPage), findsOneWidget);
      expect(locationOf(tester), link);
    });

    testWidgets('arranque en frío con la URI completa del esquema wallet://', (
      tester,
    ) async {
      await pumpRouterApp(
        tester,
        FakeAuthRepository(),
        initialLocation: 'wallet://unsaac$link',
      );
      final location = Uri.parse(locationOf(tester));
      expect(location.path, AppRoutes.login);
      expect(location.queryParameters[AppRoutes.fromParam], link);

      await tester.enterText(
        find.byKey(LoginPage.emailKey).first,
        'ana@unsaac.edu.pe',
      );
      await tester.enterText(find.byKey(LoginPage.passwordKey).first, 'clave1');
      await tester.tap(find.byKey(LoginPage.submitKey));
      await tester.pumpAndSettle();
      expect(find.byType(MovementDetailPage), findsOneWidget);
    });

    testWidgets('un from externo no provoca una redirección abierta', (
      tester,
    ) async {
      await pumpRouterApp(
        tester,
        FakeAuthRepository(),
        initialLocation: '/login?from=//sitio-malicioso.com',
      );
      await tester.enterText(
        find.byKey(LoginPage.emailKey).first,
        'ana@unsaac.edu.pe',
      );
      await tester.enterText(find.byKey(LoginPage.passwordKey).first, 'clave1');
      await tester.tap(find.byKey(LoginPage.submitKey));
      await tester.pumpAndSettle();

      expect(locationOf(tester), AppRoutes.home);
      expect(find.byType(Scaffold), findsWidgets);
    });
  });
}
