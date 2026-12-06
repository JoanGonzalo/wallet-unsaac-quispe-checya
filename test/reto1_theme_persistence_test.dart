import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';

import 'support/fake_auth_repository.dart';

/// Reto 1 — Tema persistente entre sesiones.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPreferencesThemePreferences> buildPreferences([
    Map<String, Object> initial = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(initial);
    return SharedPreferencesThemePreferences(
      await SharedPreferences.getInstance(),
    );
  }

  group('ThemePreferences (guardar / recuperar)', () {
    test('sin valor guardado devuelve ThemeMode.system', () async {
      final preferences = await buildPreferences();

      expect(preferences.loadMode(), ThemeMode.system);
    });

    test('guarda y recupera cada modo', () async {
      final preferences = await buildPreferences();

      for (final mode in ThemeMode.values) {
        await preferences.saveMode(mode);
        expect(preferences.loadMode(), mode);
      }
    });

    test('un valor de texto desconocido se trata como system', () async {
      final preferences = await buildPreferences({
        SharedPreferencesThemePreferences.modeKey: 'morado-fosforescente',
      });

      expect(preferences.loadMode(), ThemeMode.system);
    });

    test('un valor de otro tipo (corrupto) no lanza y usa system', () async {
      final preferences = await buildPreferences({
        SharedPreferencesThemePreferences.modeKey: 42,
      });

      expect(() => preferences.loadMode(), returnsNormally);
      expect(preferences.loadMode(), ThemeMode.system);
    });
  });

  group('ThemeCubit persiste cada cambio', () {
    test('setMode escribe el modo y una nueva lectura lo recupera', () async {
      final preferences = await buildPreferences();
      final cubit = ThemeCubit(preferences: preferences);

      await cubit.setMode(ThemeMode.dark);
      await cubit.close();

      // Simula cerrar y reabrir la app: nueva instancia de preferencias
      // sobre el mismo almacenamiento.
      final reopened = SharedPreferencesThemePreferences(
        await SharedPreferences.getInstance(),
      );
      expect(reopened.loadMode(), ThemeMode.dark);
      expect(
        ThemeCubit(initialMode: reopened.loadMode()).state.mode,
        ThemeMode.dark,
      );
    });

    late SharedPreferencesThemePreferences preferences;

    blocTest<ThemeCubit, ThemeState>(
      'toggle recorre claro → oscuro → sistema → claro y guarda cada paso',
      setUp: () async => preferences = await buildPreferences(),
      build: () =>
          ThemeCubit(preferences: preferences, initialMode: ThemeMode.light),
      act: (cubit) async {
        await cubit.toggle();
        await cubit.toggle();
        await cubit.toggle();
      },
      expect: () => const [
        ThemeState(mode: ThemeMode.dark),
        ThemeState(mode: ThemeMode.system),
        ThemeState(mode: ThemeMode.light),
      ],
      verify: (_) => expect(preferences.loadMode(), ThemeMode.light),
    );
  });

  group('Integración con la app', () {
    testWidgets('el botón refleja el modo y persiste al pulsarlo', (
      tester,
    ) async {
      final preferences = await buildPreferences({
        SharedPreferencesThemePreferences.modeKey: 'light',
      });

      await tester.pumpWidget(
        WalletApp(
          authRepository: signedInAuth(),
          firebaseStatus: const FirebaseStatus.notConfigured(),
          themePreferences: preferences,
          initialThemeMode: preferences.loadMode(),
        ),
      );
      await tester.pumpAndSettle();

      MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app().themeMode, ThemeMode.light);
      expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);

      await tester.tap(find.byTooltip('Tema: claro. Cambiar a oscuro'));
      await tester.pumpAndSettle();

      expect(app().themeMode, ThemeMode.dark);
      expect(find.byTooltip('Tema: oscuro. Cambiar a sistema'), findsOneWidget);
      expect(preferences.loadMode(), ThemeMode.dark);
    });
  });
}
