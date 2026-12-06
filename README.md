# Wallet UNSAAC — Unidad II (sesiones 1 a 6)

Aplicativo de finanzas personales del curso **Desarrollo de Software II
(IF616BIN)** — Escuela Profesional de Ingeniería Informática y de Sistemas,
UNSAAC. Proyecto guía de la Unidad II, construido sesión a sesión.

- **Autor:** Joan Gonzalo Quispe Checya — 220552
- **Docente:** Mtro. Ing. Yover Collantes Valer

## Estado verificado

| Verificación | Resultado |
|---|---|
| `flutter --version` | Flutter 3.47.8 · Dart 3.13.7 (canal estable) |
| `flutter analyze` | No issues found! |
| `flutter test` | 71 pruebas aprobadas (Sesión 2: taller + 4 retos) |
| Plataforma | Android (`applicationId` `pe.edu.unsaac.wallet_unsaac`) |

## Ejecutar y probar

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Opciones de demostración (para capturar evidencias):

```bash
flutter run --dart-define=DEMO_LATENCY_MS=4000     # ver el estado de carga
flutter run --dart-define=DEMO_FAILURES=1          # falla la carga inicial
flutter run --dart-define=DEMO_WRITE_FAILURES=1    # falla la primera escritura
```

## Sesión 2 — Flujo BLoC de movimientos (entregable D1)

Rama `sesion-02`. El `BalanceCubit` de la Sesión 1 se reemplazó por un
`MovementsBloc` con eventos y estados sellados; la pantalla ya no llama al
repositorio.

| Pieza | Decisión |
|---|---|
| Eventos | `MovementsStarted`, `MovementAdded`, `MovementRemoved`, `MovementsCleared` (sellados, `final`, nombres en pasado, carga útil en `props`). |
| Estados | `MovementsInitial`, `MovementsLoading`, `MovementsReady(summary)`, `MovementsFailure(message)`; la pantalla usa un `switch` exhaustivo. |
| Repositorio | Cada operación devuelve el `WalletSummary` actualizado (sin segunda lectura); `removeMovement` es idempotente; la implementación en memoria copia la semilla y devuelve `List.unmodifiable`. |
| Bloc | `_execute` concentra el patrón: comprobar `emit.isDone`, ejecutar, emitir `Ready` o `Failure` con un mensaje estable. Solo la carga inicial emite `Loading`. |
| Inyección | `MultiRepositoryProvider` → `MultiBlocProvider` (`lazy: false` + `MovementsStarted`) → `BlocBuilder<ThemeCubit>`. |

### Pruebas de la Sesión 2

| Archivo | Casos |
|---|---|
| `test/movements_bloc_test.dart` | estado inicial, `[Loading, Ready]` al iniciar, alta, baja, supresión (no emite si no cambia), limpieza, error de lectura, error de alta, error de baja |
| `test/movements_state_test.dart` | igualdad de `Movement`, fecha en la identidad, igualdad de `WalletSummary`, de `MovementsReady` y de `MovementsFailure` |
| `test/widget_test.dart` | el botón «Ingreso» agrega un movimiento y recalcula el saldo |

### Retos de la Sesión 2

Cada reto se trabajó en su rama (`reto-1` … `reto-4`) y se integró en
`sesion-02` con un merge `--no-ff`.

| Reto | Decisión | Pruebas |
|---|---|---|
| 1. Edición | `Movement.copyWith` no acepta `id`; `updateMovement` reemplaza por id en la misma posición (id inexistente → mismo resumen); diálogo mínimo de título y monto que devuelve el movimiento editado. | `test/s2_reto1_edit_movement_test.dart` |
| 2. Guardado visible | `MovementsReady.isSaving` + `copyWith`. Alta y edición emiten `Ready(isSaving: true)` antes de llamar al repositorio. Si la escritura falla se emite `MovementsFailure`: un error de guardado debe ser explícito. | `test/s2_reto2_saving_test.dart` |
| 3. Error visible | `BlocListener` con `listenWhen: current is MovementsFailure && previous != current` muestra un SnackBar con «Reintentar». `MovementsFailure.previous` conserva el último `Ready`: un fallo de escritura mantiene la lista; un fallo de carga inicial muestra la vista de error. | `test/s2_reto3_failure_snackbar_test.dart` |
| 4. Filtro | `MovementFilter { all, income, expense }` vive en el estado de presentación (no en `WalletSummary`). `buildWhen` evita reconstruir la vista (y la tarjeta de saldo) cuando solo cambia el filtro; un `BlocSelector` reconstruye el selector y la lista. El filtro se conserva al agregar. | `test/s2_reto4_filter_test.dart` |

### Errores frecuentes

| Síntoma | Causa | Corrección |
|---|---|---|
| La prueba espera `Loading` en el alta | El alta no emite `Loading` por diseño | Ajustar la expectativa |
| El bloc no emite tras un cambio | Falta un campo en `props` | Completar Equatable |
| `ProviderNotFoundException` | El `BlocProvider` quedó por encima del `RepositoryProvider` | Respetar el orden de providers |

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
5. No versionar `google-services.json`, `key.properties`, `*.jks`,
   `*.keystore` ni `serviceAccountKey.json` (ya están en `.gitignore`).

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
