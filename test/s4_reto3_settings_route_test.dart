import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/profile_page.dart';
import 'package:wallet_unsaac/features/settings/domain/settings_section.dart';
import 'package:wallet_unsaac/features/settings/presentation/pages/settings_page.dart';
import 'package:wallet_unsaac/features/settings/presentation/pages/settings_section_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import 'support/fake_auth_repository.dart';
import 'support/router_harness.dart';

/// Reto 3 (S4): tercera rama /settings con subruta /settings/:section.
void main() {
  group('Reto 3 (S4) · ruta de ajustes con parámetros', () {
    test('tryParse valida contra una lista cerrada', () {
      expect(SettingsSection.tryParse('tema'), SettingsSection.tema);
      expect(
        SettingsSection.tryParse(' Privacidad '),
        SettingsSection.privacidad,
      );
      expect(SettingsSection.tryParse('hackeo'), isNull);
    });

    testWidgets('goNamed abre la sección y la rama conserva su estado', (
      tester,
    ) async {
      await pumpRouterApp(tester, FakeAuthRepository(initialUser: testUser));

      await tester.tap(find.text('Ajustes').last);
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('settings-tema')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsSectionPage), findsOneWidget);
      expect(find.text('Tema y color'), findsOneWidget);
      expect(locationOf(tester), '${AppRoutes.settings}/tema');

      // Cambiar de pestaña y volver: las tres ramas conservan su pila.
      await tester.tap(find.text('Perfil').last);
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
      await tester.tap(find.text('Billetera').last);
      await tester.pumpAndSettle();
      expect(find.byType(WalletHomePage), findsOneWidget);
      await tester.tap(find.text('Ajustes').last);
      await tester.pumpAndSettle();
      expect(locationOf(tester), '${AppRoutes.settings}/tema');
      expect(find.text('Tema y color'), findsOneWidget);
    });

    testWidgets('un parámetro inválido muestra el aviso con salida', (
      tester,
    ) async {
      await pumpRouterApp(
        tester,
        FakeAuthRepository(initialUser: testUser),
        initialLocation: '${AppRoutes.settings}/hackeo',
      );

      expect(find.byKey(SettingsSectionPage.invalidKey), findsOneWidget);
      expect(find.text(SettingsSectionPage.invalidTitle), findsWidgets);

      await tester.tap(find.text('Ver ajustes'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(locationOf(tester), AppRoutes.settings);
    });

    testWidgets('la sección de privacidad cambia el estado compartido', (
      tester,
    ) async {
      await pumpRouterApp(
        tester,
        FakeAuthRepository(initialUser: testUser),
        initialLocation: '${AppRoutes.settings}/privacidad',
      );
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Billetera').last);
      await tester.pumpAndSettle();
      expect(find.text('S/ ••••••'), findsWidgets);
    });
  });
}
