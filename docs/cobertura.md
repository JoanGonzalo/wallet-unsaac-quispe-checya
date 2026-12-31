# Reporte de cobertura — Sesión 9 (D5)

**Proyecto:** Wallet UNSAAC (`IF616BIN`, UNSAAC 2026-II)  
**Comando ejecutado:** `flutter test --coverage`  
**Archivo fuente:** `coverage/lcov.info` (excluido de Git mediante `.gitignore`)

## Resumen general

- **Pruebas unitarias y de widget:** `250` aprobadas, `0` fallidas, `0` omitidas (`flutter analyze`: `No issues found!`).
- **Cobertura total de líneas:** **`2 636 / 3 050` = `86.43 %`** en `79` archivos fuente medidos.

| Capa | Líneas cubiertas | Líneas totales | Cobertura |
|---|---:|---:|---:|
| Dominio (`*/domain/*`) | 254 | 266 | **95.49 %** |
| Presentación (`*/presentation/*`) | 1 804 | 1 971 | **91.53 %** |
| Core / App (`core/*`, `app.dart`) | 245 | 260 | **94.23 %** |
| Datos (`*/data/*`) | 333 | 553 | **60.22 %** |
| **Total** | **2 636** | **3 050** | **86.43 %** |

## Exclusiones y brechas justificadas

La cobertura se utiliza como termómetro de riesgo y no como meta ciega del 100 %:

1. **`lib/features/wallet/data/repositories/firestore_wallet_repository.dart` (0/108)** y **`lib/features/auth/data/repositories/firebase_auth_repository.dart` (0/42)**: interactúan directamente con los canales nativos de `cloud_firestore` y `firebase_auth`, que no corren en el motor headless de `flutter test`. Sus mappers (`movement_firestore_mapper.dart`, `firebase_auth_error_mapper.dart`) sí están cubiertos en pruebas unitarias, y las reglas de seguridad de Firestore se validaron con **30/30 casos** contra **Firebase Local Emulator Suite** (`tool/verify_firestore_rules.py`).
2. **`lib/features/wallet/data/repositories/flaky_wallet_repository.dart` (13/34)**: decorador utilizado exclusivamente para demos controladas con `--dart-define=DEMO_FAILURES`.
3. **Eventos `Equatable` y constructores `toString()` menores** (`movements_event.dart`, `auth_event.dart`, `exchange_failure.dart`): getters triviales sin ramificaciones críticas de negocio.

## Cobertura priorizada en caminos críticos

- Reglas de dominio (`WalletSummary`, `DashboardCalculator`, `DashboardCsvExporter`, `MonthExpenseComparison`, `DailyBalancePoint`, `AuthValidators`, `OpenMeteoMapper`, `ExchangeRateMapper`): **95.49 %**.
- BLoCs y Cubits (`MovementsBloc`, `AuthBloc`, `WeatherBloc`, `ExchangeRateBloc`, `ThemeCubit`, `PrivacyCubit`) verificados con `bloc_test` y `mocktail` (verificación de llamadas `verify(...).called(1)`).
- Flujos críticos de interfaz (`WalletHomePage`, `DashboardPage`, `WeatherCard`, `ExchangeRateCard`, `MovementFormSheet`, `TrashPage`, `AppRouter`): **91.53 %**.
