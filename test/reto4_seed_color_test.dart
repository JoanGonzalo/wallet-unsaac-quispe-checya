import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/seed_colors.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/seed_color_picker.dart';

import 'support/fake_auth_repository.dart';

/// Reto 4 — Color semilla configurable.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const azul = Color(0xFF1E5AA8);

  group('ThemeState', () {
    test('el color semilla por defecto es el granate UNSAAC', () {
      expect(const ThemeState().seedColor, SeedColors.granate);
    });

    test('seedColor participa en la igualdad (props)', () {
      const a = ThemeState(mode: ThemeMode.dark);
      const b = ThemeState(mode: ThemeMode.dark, seedColor: azul);

      expect(a, isNot(equals(b)));
      expect(b, const ThemeState(mode: ThemeMode.dark, seedColor: azul));
      expect(a.props, contains(SeedColors.granate));
    });
  });

  test('el catálogo ofrece al menos cuatro colores distintos', () {
    final colors = SeedColors.options.map((o) => o.color).toSet();
    expect(colors.length, greaterThanOrEqualTo(4));
  });

  group('AppTheme parametrizado', () {
    for (final brightness in Brightness.values) {
      test('el primary coincide con ColorScheme.fromSeed ($brightness)', () {
        final theme = brightness == Brightness.light
            ? AppTheme.light(azul)
            : AppTheme.dark(azul);
        final expected = ColorScheme.fromSeed(
          seedColor: azul,
          brightness: brightness,
        );

        expect(theme.colorScheme.primary, expected.primary);
        expect(theme.colorScheme.onPrimary, expected.onPrimary);
        expect(theme.colorScheme.brightness, brightness);
      });
    }

    test('dos semillas distintas producen primary distinto', () {
      expect(
        AppTheme.light(azul).colorScheme.primary,
        isNot(AppTheme.light(SeedColors.granate).colorScheme.primary),
      );
    });
  });

  group('ThemeCubit.setSeedColor', () {
    blocTest<ThemeCubit, ThemeState>(
      'cambia la semilla y conserva el modo',
      build: () => ThemeCubit(initialMode: ThemeMode.dark),
      act: (cubit) => cubit.setSeedColor(azul),
      expect: () => const [ThemeState(mode: ThemeMode.dark, seedColor: azul)],
    );

    blocTest<ThemeCubit, ThemeState>(
      'el botón de tema conserva la semilla elegida',
      build: () => ThemeCubit(initialMode: ThemeMode.light),
      act: (cubit) async {
        await cubit.setSeedColor(azul);
        await cubit.toggle();
      },
      expect: () => const [
        ThemeState(mode: ThemeMode.light, seedColor: azul),
        ThemeState(mode: ThemeMode.dark, seedColor: azul),
      ],
    );

    test(
      'la semilla se persiste y un valor desconocido vuelve al granate',
      () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = SharedPreferencesThemePreferences(
          await SharedPreferences.getInstance(),
        );
        await ThemeCubit(preferences: preferences).setSeedColor(azul);
        expect(preferences.loadSeedColor(), azul);

        SharedPreferences.setMockInitialValues({
          SharedPreferencesThemePreferences.seedKey: 0x12345678,
        });
        final corrupt = SharedPreferencesThemePreferences(
          await SharedPreferences.getInstance(),
        );
        expect(corrupt.loadSeedColor(), SeedColors.granate);
      },
    );
  });

  testWidgets(
    'el selector aplica el color a toda la app, indica el activo y no '
    'cambia el modo',
    (tester) async {
      await tester.pumpWidget(
        WalletApp(
          authRepository: signedInAuth(),
          firebaseStatus: const FirebaseStatus.notConfigured(),
          initialThemeMode: ThemeMode.dark,
        ),
      );
      await tester.pumpAndSettle();

      MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
      final granatePrimary = app().darkTheme!.colorScheme.primary;

      await tester.tap(find.byTooltip(SeedColorButton.tooltip));
      await tester.pumpAndSettle();

      expect(find.byType(SeedSwatch), findsNWidgets(SeedColors.options.length));
      SeedSwatch swatch(String name) => tester.widget<SeedSwatch>(
        find.byWidgetPredicate((w) => w is SeedSwatch && w.option.name == name),
      );
      expect(swatch('Granate UNSAAC').selected, isTrue);
      expect(swatch('Azul andino').selected, isFalse);

      await tester.tap(find.bySemanticsLabel('Azul andino'));
      await tester.pumpAndSettle();

      expect(swatch('Azul andino').selected, isTrue);
      expect(swatch('Granate UNSAAC').selected, isFalse);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      final expected = ColorScheme.fromSeed(
        seedColor: azul,
        brightness: Brightness.dark,
      );
      expect(app().darkTheme!.colorScheme.primary, expected.primary);
      expect(app().darkTheme!.colorScheme.primary, isNot(granatePrimary));
      expect(
        app().theme!.colorScheme.primary,
        ColorScheme.fromSeed(seedColor: azul).primary,
      );
      expect(app().themeMode, ThemeMode.dark);
    },
  );
}
