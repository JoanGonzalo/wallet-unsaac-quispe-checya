# Wallet UNSAAC — Sesión 1: taller y cuatro retos

Aplicativo de finanzas personales del curso **Desarrollo de Software II
(IF616BIN)** — Escuela Profesional de Ingeniería Informática y de Sistemas,
UNSAAC. Sesión 1 de la Unidad II (lunes 9 de noviembre de 2026).

- **Autor:** [Nombre y apellidos] — [código]
- **Docente:** Mtro. Ing. Yover Collantes Valer

## Estado verificado

| Verificación | Resultado |
|---|---|
| `flutter --version` | Flutter 3.47.8 · Dart 3.13.7 (canal estable) |
| `flutter analyze` | No issues found! |
| `flutter test` | 46 pruebas aprobadas |
| Plataforma | Android (`applicationId` `pe.edu.unsaac.wallet_unsaac`) |

## Ejecutar y probar

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Opciones de demostración (Reto 3, para capturar evidencias):

```bash
flutter run --dart-define=DEMO_LATENCY_MS=4000   # ver el estado de carga
flutter run --dart-define=DEMO_FAILURES=1        # ver error y reintento
```

## Retos implementados

| Reto | Qué hace | Archivos principales | Pruebas |
|---|---|---|---|
| 1. Tema persistente | Recuerda el modo entre sesiones con `shared_preferences`; ciclo claro → oscuro → sistema; valor corrupto → `system`. Lectura en `main` antes de `runApp`; escritura en el Cubit. | `core/theme/theme_preferences.dart`, `theme_cubit.dart`, `main.dart`, `widgets/theme_mode_button.dart` | `test/reto1_theme_persistence_test.dart` |
| 2. Saldo privado | Botón de ojo que enmascara saldo, ingresos, egresos y movimientos sin recargar datos. | `presentation/cubit/privacy_*.dart`, `balance_card.dart`, `movement_tile.dart` | `test/reto2_privacy_test.dart` |
| 3. Estados del saldo | `BalanceCubit` con estados sellados `Initial/Loading/Success/Failure`, reintento y pull-to-refresh. La pantalla no toca el repositorio. | `presentation/cubit/balance_*.dart`, `wallet_home_page.dart`, `app.dart` | `test/reto3_balance_cubit_test.dart` |
| 4. Color semilla | Cinco semillas Material 3; se aplica en claro y oscuro; indicador con `BlocSelector`; se persiste. | `core/theme/seed_colors.dart`, `theme_state.dart`, `app_theme.dart`, `widgets/seed_color_picker.dart` | `test/reto4_seed_color_test.dart` |

## Configurar Firebase

1. Crear el proyecto en <https://console.firebase.google.com/>.
2. Registrar una app **Android** con `pe.edu.unsaac.wallet_unsaac`.
3. `dart pub global activate flutterfire_cli` y `flutterfire configure`.
4. `flutter run`: la tarjeta inferior debe mostrar «Firebase: conectado».

Mientras `lib/firebase_options.dart` conserve los marcadores `REEMPLAZAR_...`,
la app arranca en modo local («Firebase: no configurado»).

## Estructura

```text
lib/
├── main.dart                 # binding → Firebase → preferencias → runApp
├── app.dart                  # providers (repositorio, Theme/Privacy/Balance)
├── firebase_options.dart
├── core/
│   ├── config/               # FirebaseBootstrap, FirebaseStatus
│   ├── theme/                # ThemeState, ThemeCubit, ThemePreferences,
│   │                         # AppTheme, SeedColors
│   └── utils/                # MoneyFormat, máscara de importes
└── features/wallet/
    ├── domain/               # Movement, WalletSummary, WalletRepository
    ├── data/                 # InMemoryWalletRepository, FlakyWalletRepository
    └── presentation/
        ├── cubit/            # PrivacyCubit, BalanceCubit y sus estados
        ├── pages/            # WalletHomePage
        └── widgets/          # BalanceCard, MovementTile, ThemeModeButton,
                              # SeedColorPicker, FirebaseStatusCard
```

Regla de dependencia: `presentation → domain ← data`. Diagrama en
[`docs/arquitectura.md`](docs/arquitectura.md).

## Capturas

Ver la carpeta [`docs/capturas/`](docs/capturas/).

## Referencias

- Angelov, F. (2026). *flutter_bloc* (Versión 9.1.1) [Software]. https://pub.dev/packages/flutter_bloc
- Bloc Library. (2026). *Bloc library documentation*. https://bloclibrary.dev/
- Google. (2026). *Flutter documentation*. https://docs.flutter.dev/
- Shared Preferences. (2026). *shared_preferences* (Versión 2.5.6) [Software]. https://pub.dev/packages/shared_preferences
