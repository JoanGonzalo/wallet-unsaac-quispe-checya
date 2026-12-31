# Wallet UNSAAC — Unidad II (sesiones 1 a 9)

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
| `flutter test` | 250 pruebas aprobadas (Sesión 9: taller + 3 retos) · 86.43 % cobertura |
| `python tool/verify_firestore_rules.py` | 30/30 casos de la matriz de reglas (Firebase Emulator Suite) |
| `python tool/scan_secrets.py` | 0 secretos en 199 archivos y 84 commits |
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
flutter run --dart-define=DEMO_SESSION_TTL_S=20    # la sesión local expira (S3 R3)
flutter run --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2  # Firebase Emulator Suite
flutter run --dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example  # S7 servidor apagado
flutter run --dart-define=OPEN_METEO_API_KEY=...           # clave en compilación (nunca en Git)
flutter run --dart-define=AUTH_SERVICE_API_KEY=...         # S7 Reto 3 (Authorization: Bearer)
adb shell am start -a android.intent.action.VIEW -d "wallet://unsaac/movement/tx-001"  # S4 R1
```

## Sesión 9 — Pruebas, rendimiento y seguridad (entregable D5)

Rama `sesion-09` (`s9-reto1` … `s9-reto3`, etiqueta `sesion-09-retos`). Se amplía la pirámide de pruebas con `mocktail ^1.0.5` e `integration_test`, se mide cobertura real, se perfila el rendimiento con benchmarks reproducibles y se audita la seguridad con reglas, escaneo de secretos y ofuscación.

### Pirámide de pruebas y cobertura

| Nivel | Cantidad | Ejemplos |
|---|---:|---|
| Unitarias (dominio, mappers, repositorios `MockClient`, benchmarks, seguridad) | ~130 | `dashboard_calculator_test.dart`, `weather_repository_test.dart`, `dashboard_edge_test.dart`, `weather_failure_messages_test.dart`, `s9_reto1..3` |
| BLoC / Cubit (`bloc_test` + `mocktail` con `verify`) | ~60 | `mocktail_auth_bloc_test.dart`, `mocktail_weather_bloc_test.dart`, `movements_bloc_test.dart`, `auth_bloc_test.dart` |
| Widget (pantallas, formularios, gráficas, navegación `GoRouter`) | ~60 | `dashboard_page_test.dart`, `weather_card_test.dart`, `movement_form_test.dart`, `navigation_test.dart` |
| **Total unitarias + widget** | **250** | `flutter test --coverage` → **`2 636 / 3 050` líneas = `86.43 %`** (Dominio `95.49 %`, Presentación `91.53 %`, Core/App `94.23 %`, Datos `60.22 %`) |
| Integración (`integration_test/app_test.dart`) | **1** | Flujo acceso → billetera → panel (`IntegrationTestWidgetsFlutterBinding`; requiere dispositivo/emulador Android conectado) |

### Documentos de D5

- **Cobertura:** [docs/cobertura.md](docs/cobertura.md) (`flutter test --coverage` → `86.43 %`).
- **Rendimiento:** [docs/informe_rendimiento.md](docs/informe_rendimiento.md) (`dart run tool/benchmark_dashboard.dart`: `8.03 ms` para 1 000 movs, `9.07 ms` para 10 000 movs; `RepaintBoundary` en gráficas; decisión fundamentada de no usar `compute`).
- **Seguridad y ofuscación:** [docs/seguridad.md](docs/seguridad.md) (checklist Firebase + OWASP MASVS, 30/30 reglas en emulador, 0 secretos en 84 commits, compilación ofuscada con `--obfuscate --split-debug-info=build/symbols` y 3 hallazgos priorizados).

### Retos de la Sesión 9

| Reto | Comando / Decisión | Pruebas |
|---|---|---|
| 1. Pruebas de reglas automatizadas | `firebase emulators:exec --only auth,firestore "python tool/verify_firestore_rules.py"` (30/30 casos reales en emulador sin tocar producción) + verificación estática de `firestore.rules`. | `test/s9_reto1_firestore_rules_test.dart` |
| 2. Benchmark de cálculo del panel | `dart run tool/benchmark_dashboard.dart` sobre 1 000 y 10 000 movimientos comparando hilo principal (`8.03 ms` / `9.07 ms`) frente a `Isolate.run` (`8.47 ms` / `11.38 ms`): `compute` no aporta en este volumen. | `test/s9_reto2_dashboard_benchmark_test.dart` |
| 3. Escaneo de secretos | `python tool/scan_secrets.py` sobre los 199 archivos rastreados y los 84 commits del historial completo: `0` hallazgos. | `test/s9_reto3_secret_scan_test.dart` |

### Lista de verificación de D5 (Sesión 9)

- [x] Suite de 250 pruebas unitarias/widget en verde (10 nuevas del taller + 7 de retos).
- [x] 1 prueba de integración en `integration_test/app_test.dart` (entorno documentado).
- [x] Cobertura generada y explicada en `docs/cobertura.md` (`86.43 %`).
- [x] Informe de rendimiento con benchmark reproducible y optimizaciones en `docs/informe_rendimiento.md`.
- [x] Checklist de seguridad, reglas verificadas (30/30) y escaneo de secretos (`0` hallazgos) en `docs/seguridad.md`.
- [x] Ofuscación probada (`--obfuscate --split-debug-info=build/symbols`) y documentada.
- [x] Revisión por pares y 3 hallazgos priorizados registrados.
- [x] `flutter analyze` sin observaciones y README actualizado.

## Sesión 8 — Panel, gráficas y avance del proyecto (cierre de D4 y E3)

Rama `sesion-08` (`s8-reto1` … `s8-reto3`, etiqueta `sesion-08-retos`). Se agrega la pestaña **Panel** (`/dashboard`) en el `StatefulShellRoute.indexedStack` reutilizando el mismo `MovementsBloc` sin crear una segunda fuente de datos.

### Cálculo en dominio y filtros (`DashboardCalculator`)

- `DashboardCalculator.build(summary, type:, from:, to:)` vive en `features/dashboard/domain/entities/dashboard_data.dart` sin importar Flutter, `fl_chart` ni Firestore.
- **Filtrado antes de agregar**: los filtros de tipo (`Todos`, `Ingresos`, `Egresos`) y rango de fechas (`showDateRangePicker` + «Quitar fechas») se aplican antes de sumar, garantizando coherencia exacta entre el contador de movimientos, las tarjetas KPI (`Ingresos`, `Egresos`, `Saldo`) y todas las gráficas.
- **Decisiones de diseño de las gráficas (`fl_chart 1.3.0`)**:
  - *Gráfico circular por categoría (`PieChart`)*: categorías ordenadas de mayor a menor; el porcentaje dentro del sector solo se dibuja si alcanza al menos `8 %` para evitar solapamientos; leyenda lateral con color, nombre y monto en soles.
  - *Gráfico de barras por mes (`BarChart`)*: dos barras por mes (`Ingresos` en `primary`, `Egresos` en `error`), eje Y desde cero con margen superior del `25 %`, meses en orden cronológico abreviado (`nov 26`, `dic 26`) y grilla horizontal suave.
  - *Rendimiento*: cada gráfica se envuelve en `RepaintBoundary` y recibe datos ya agregados (`DashboardData`), nunca la lista cruda de movimientos.

### Retos de la Sesión 8

| Reto | Decisión | Pruebas |
|---|---|---|
| 1. Gráfica de líneas | `DailyBalancePoint` y serie `dailyBalance` calculados en `DashboardCalculator` agrupando por día calendario en orden cronológico; visualizada en `LineChart` con estado vacío coherente. | `test/s8_reto1_balance_line_chart_test.dart` |
| 2. Comparación mes anterior | `MonthExpenseComparison` y `DashboardCalculator.compareLastMonths` calculan variación porcentual de egresos con manejo explícito de división por cero (`previous.expenses == 0` → `percentChange == null`, sin `NaN`/`Infinity`); tarjeta con flecha y porcentaje. | `test/s8_reto2_month_comparison_test.dart` |
| 3. Exportar a CSV | `DashboardCsvExporter.exportCategories` genera CSV RFC 4180 (`categoria,movimientos,total_pen`) y lo copia al portapapeles desde el `AppBar`. **Qué no se exporta**: nunca se incluyen `uid`, correo, tokens, contraseñas ni IDs internos de documentos. | `test/s8_reto3_csv_export_test.dart` |

### Sustentación de avance del proyecto integrador (E3 — 50 %)

- **Guion de demo (5 min)**: (1) Problema y usuario (30 s); (2) Flujo principal: login, alta/edición, Panel con filtros y gráficas (2 min); (3) Arquitectura por capas, Firestore, APIs REST y gráficas (1 min); (4) Pruebas automatizadas y evidencias (45 s); (5) Brechas y plan de cierre (45 s).
- **Brechas identificadas y plan de cierre (S9–S10)**: ampliar pruebas con `mocktail` e `integration_test`, medir cobertura (`flutter test --coverage`), perfilar rendimiento y validar seguridad/ofuscación (Sesión 9) antes del empaquetado final Android (Sesión 10).

### Lista de verificación de D4 / E3 (Sesión 8)

- [x] Servicio externo integrado (S7) + panel con indicadores y gráficas (S8).
- [x] Filtros por tipo y rango de fechas con recálculo coherente en dominio.
- [x] Estados de carga, error (con reintento) y vacío cubiertos.
- [x] Pestaña «Panel» integrada en el shell conservando el estado de las 4 ramas.
- [x] Pruebas unitarias de cálculo y pruebas de widget del panel y retos.
- [x] `flutter analyze` y suite completa en verde.
- [x] Guion de demo E3, brechas y plan de cierre documentados.

## Sesión 7 — APIs REST y manejo de errores (base de D4)

Rama `sesion-07` (`s7-reto1` … `s7-reto3`, etiqueta `sesion-07-retos`). Se integra la API pública **Open-Meteo** (`https://api.open-meteo.com/v1/forecast`, licencia CC BY 4.0, datos meteorológicos para Cusco `-13.5318, -71.9675`) desacoplada por completo de Firestore y del CRUD financiero.

### Tabla de errores y mensajes (`WeatherMessages`)

| Motivo (`WeatherFailureReason`) | Origen | Reintento automático | Mensaje al usuario |
|---|---|---|---|
| `network` | `SocketException` / `http.ClientException` | Sí (1 reintento, 400 ms) | Sin conexión. Revisa tu red e inténtalo de nuevo. |
| `timeout` | `TimeoutException` (> 8 s) | Sí (1 reintento, 400 ms) | El servicio tardó demasiado. Inténtalo de nuevo. |
| `unauthorized` | HTTP `401` o clave ausente | No | El servicio rechazó la credencial de acceso. |
| `forbidden` | HTTP `403` (Reto 3) | No | Acceso denegado (403). Verifica los permisos o restricciones de tu clave. |
| `notFound` | HTTP `404` | No | No se encontró el recurso solicitado. |
| `server` | HTTP `5xx` | Sí (1 reintento, 400 ms) | El servicio externo no está disponible en este momento. |
| `invalidResponse` | JSON malformado o campos faltantes | No | La respuesta del servicio no tiene el formato esperado. |
| `unknown` | Otros códigos / excepciones | No | Ocurrió un error inesperado. |

### Política de reintentos y `--dart-define`

- **Reintento acotado**: `OpenMeteoWeatherRepository` realiza a lo sumo 1 reintento automático tras `400 ms` únicamente para fallos transitorios (`network`, `timeout`, `server`). Los errores de cliente (`401`, `403`, `404`, `invalidResponse`) no se reintentan porque repetir la petición no corrige el problema. En la interfaz el usuario cuenta siempre con el botón **«Reintentar»**.
- **Configuración segura**: URL base y claves se inyectan con `String.fromEnvironment` (`OPEN_METEO_BASE_URL`, `OPEN_METEO_API_KEY`, `EXCHANGE_RATE_BASE_URL`, `AUTH_SERVICE_BASE_URL`, `AUTH_SERVICE_API_KEY`). Ninguna clave vive en el código ni en `README.md`.
- **Servidor apagado / aislamiento**: al ejecutar con `--dart-define=OPEN_METEO_BASE_URL=https://host-invalido.example`, `WeatherCard` muestra el mensaje traducido y «Reintentar» mientras el saldo y el CRUD en Firestore (`MovementsBloc`) siguen operando normalmente porque son fuentes independientes con contratos y blocs separados.

### Retos de la Sesión 7

| Reto | Decisión | Pruebas |
|---|---|---|
| 1. Segunda fuente REST | Tipo de cambio USD → PEN vía **Open ER-API** (`https://open.er-api.com/v6/latest/USD`, acceso abierto sin clave, atribución a ExchangeRate-API). Capas propias en `features/exchange/` (`ExchangeRate`, `ExchangeRateRepository`, `ExchangeRateMapper`, `HttpExchangeRateRepository`, `ExchangeRateBloc`, `ExchangeRateCard`). No interfiere con el clima ni con Firestore. | `test/s7_reto1_exchange_rate_test.dart` |
| 2. Caché de última respuesta | `WeatherCache` + `SharedPreferencesWeatherCache` persiste solo los campos públicos de `Weather` bajo `weather_last_cache_v1`. Si falla la red y hay dato guardado, `WeatherBloc` emite `WeatherReady(cached, isStale: true)` y `WeatherCard` muestra la insignia **«Desactualizado (caché)»** junto a «Reintentar». Nunca se guarda la API key en caché (preferencias sin cifrar son accesibles en backups o dispositivos rooteados). | `test/s7_reto2_weather_cache_test.dart` |
| 3. Servicio autenticado | `AuthenticatedWeatherRepository` exige clave por `--dart-define=AUTH_SERVICE_API_KEY=...`, envía `Authorization: Bearer`, separa `401` (`unauthorized`) de `403` (`forbidden`) sin reintentar y redacta la clave en `toString()`. **Restricción y rotación**: limitar la clave por paquete Android/SHA-1 y alcance mínimo en el proveedor, rotarla periódicamente con ventana de solapamiento y revocarla de inmediato ante exposición. | `test/s7_reto3_authenticated_service_test.dart` |

### Lista de verificación de D4 (Sesión 7)

- [x] Servicio externo Open-Meteo integrado con `http ^1.6.0` y `Uri.replace`.
- [x] JSON validado y transformado a dominio (`OpenMeteoMapper` → `Weather`).
- [x] Estados de carga, éxito y error distinguibles en `WeatherCard`.
- [x] Reintento automático acotado (transitorios) y botón manual «Reintentar».
- [x] URL y claves con `--dart-define` (sin secretos en el repositorio).
- [x] Servidor apagado probado y documentado sin bloquear la billetera.
- [x] Firestore y APIs REST desacoplados.
- [x] Pruebas con `MockClient`, bloc y tarjeta (taller + 3 retos).
- [x] `flutter analyze` y suite completa en verde.
- [x] README y evidencias actualizadas.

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

## Sesión 6 — CRUD reactivo (entregable D3)

El bloc deja de pedir el resumen: **se suscribe** a `watchSummary()` y el
stream pasa a ser la fuente de verdad. Alta, edición y baja llaman al
repositorio; Firestore (o la memoria) emite el resumen nuevo y la lista se
repinta sola, también si el cambio vino de otro dispositivo.

| Paso | Dónde | Qué se hizo |
|---|---|---|
| 2–3 | `wallet_repository.dart`, repositorios | `updateMovement` ya existía (S2 R1); se agregó `restore(id)` para el reto 3 |
| 4 | `movements_event.dart` | `MovementUpdated`, más `MovementTrashed`, `MovementRestored`, `MovementsSearchChanged` |
| 5 | `movements_bloc.dart` | `MovementsStarted` → `Loading` + `emit.forEach(watchSummary)` con `transformer: restartable()` (un solo stream vivo; reintento o cambio de usuario cancelan el anterior) |
| 6 | `wallet_home_page.dart` | `BlocConsumer` (builder + SnackBar de error) y `BlocSelector` para el saldo |
| 7–9 | `movement_form_sheet.dart`, `movement_tile.dart` | Hoja modal única para alta/edición; la fila solo expone `onEdit`/`onDelete` |
| 10 | `wallet_home_page.dart` | `AlertDialog` con el título del movimiento antes de enviarlo a la papelera |
| 11 | `wallet_home_page.dart` | `ListView.builder` con `ValueKey(movement.id)` en cada fila |
| 12 | `wallet_home_page.dart` | Carga (indicador) · vacío (mensaje + «Registrar movimiento») · datos · error (mensaje + «Reintentar») |
| 13–14 | `test/movements_bloc_test.dart`, `test/movement_form_test.dart` | CRUD del bloc reactivo; vacío, validación, alta, edición, confirmación y claves |
| 15 | `firestore.rules`, `tool/verify_firestore_rules.py` | Aislamiento A/B, monto negativo y tipo desconocido rechazados (32/32) |

**Formulario.** Valida título vacío, monto 0, negativo o no numérico (acepta
coma decimal); la hoja no se cierra hasta que los datos son válidos. Devuelve
un `Movement` y la pantalla decide el evento: sin movimiento previo →
`MovementAdded`; con movimiento → `MovementUpdated` con el mismo `id`.

**Vacío no es un estado aparte.** `MovementsReady` con cero elementos es un
dato válido; la vista vacía ofrece la acción de crear.

### Retos de la Sesión 6

| Reto | Implementación | Prueba |
|---|---|---|
| 1. Actualización optimista | `MovementsBloc(optimistic: true)` (la app lo activa; el taller usa `false`). Alta, edición y papelera emiten primero el resumen proyectado (`WalletSummary.withAdded/withReplaced/without`) con `SyncStatus.pending`; si el repositorio responde → `synced`; si falla → `MovementsFailure(previous: último resumen confirmado, sync: rolledBack)`. El rollback usa `_confirmed` (lo último que llegó por el stream o una escritura), no una foto vieja. `SyncIndicator` muestra «Sincronizando…» / «Cambio revertido: no se pudo guardar». | `test/s6_reto1_optimistic_test.dart` (7) |
| 2. Búsqueda y filtro | `TextField` + `ChoiceChip` (Todos/Ingresos/Egresos). `MovementsReady.query` y `filter` se aplican en memoria sobre el resumen del stream (título o categoría, sin mayúsculas ni tildes). El saldo no cambia. Sin coincidencias se ve un mensaje propio con «Limpiar filtros» y el buscador sigue visible; el estado vacío real no muestra buscador. | `test/s6_reto2_search_filter_test.dart` (10) |
| 3. Papelera y restauración | La baja desde la lista es lógica (`softDelete`, `deletedAt`); SnackBar con «Deshacer». `/trash` (`TrashPage`) se reconstruye con `watchTrash()` desde el repositorio; «Restaurar» envía `MovementRestored` (`restore(id)`: `deletedAt = null`, `updatedAt` del servidor, el id y `createdAt/createdBy` se conservan). El borrado definitivo (irreversible) vive solo en la papelera y pide confirmación. | `test/s6_reto3_trash_restore_test.dart` (6) + 3 casos nuevos del verificador de reglas |

**Índice (reto 2).** La búsqueda por subcadena no puede ir a Firestore (no
hay `contains` sobre strings), por eso se filtra en el cliente sobre los
movimientos del usuario, que ya llegan por el stream. Si el filtro por tipo
se llevara a la consulta (`where deletedAt == null` + `where type == X` +
`orderBy date desc`), Firestore exigiría el índice compuesto
`(deletedAt ASC, type ASC, date DESC)`, que queda declarado en
`firestore.indexes.json` junto a los de la Sesión 5.

**Optimista y Firestore.** El listener de Firestore ya aplica *latency
compensation*: emite la escritura local antes de que el servidor confirme y
la revierte si las reglas la rechazan. El modo optimista del bloc cubre
además el modo local y el error explícito de la escritura (SnackBar + estado
`rolledBack`).

### Pruebas de la Sesión 6

| Archivo | Pruebas |
|---|---|
| `test/movements_bloc_test.dart` (grupo S6) | 7: alta, edición, baja, cambio externo por stream, filtro conservado, `restartable` (una sola suscripción y cancelación al cerrar), error del stream |
| `test/movement_form_test.dart` | 8: validaciones, vacío, alta desde vacío (título vacío, monto 0 y negativo), alta con tipo, edición con id, confirmación, claves |
| Retos 1–3 | 7 + 10 + 6 |

### Lista de D3

| N.º | Verificación | Evidencia |
|---|---|---|
| 1 | CRUD por usuario | Firestore `users/{uid}/transactions`; capturas con dos cuentas |
| 2 | Reglas verificadas | `tool/verify_firestore_rules.py` 32/32 |
| 3 | Estados de carga, vacío y error | `wallet_home_page.dart`; pruebas S2 R3 y `movement_form_test.dart` |
| 4 | Formulario validado | `MovementFormSheet` + pruebas |
| 5 | Eliminación con confirmación | `confirmTrash` / borrado definitivo en `TrashPage` |
| 6 | Saldo en dominio | `WalletSummary.balance`; `BlocSelector` del saldo |
| 7 | Lista con claves | `ListView.builder` + `ValueKey(id)` |
| 8 | Pruebas de bloc y widget | 186 en verde |
| 9 | `flutter analyze` y pruebas en verde | Sin observaciones |
| 10 | README y evidencias | Esta sección + informe PDF |

## Sesión 5 — Cloud Firestore (base de D3)

Rama `sesion-05`. Los movimientos dejan la memoria y viven en Firestore,
por usuario. La presentación no cambia: sigue dependiendo de
`WalletRepository`.

### Modelo: `users/{uid}/transactions/{txId}`

| Campo | Tipo | Restricción |
|---|---|---|
| `title` | string | 1 a 120 caracteres |
| `category` | string | hasta 60 caracteres |
| `amount` | number | > 0 |
| `type` | string | `income` o `expense` |
| `date` | timestamp | fecha del movimiento |

El `id` no es un campo: es el identificador del documento
(`DocumentSnapshot.id`). Se usa una **subcolección por usuario** y no una
colección global con `uid` porque la ruta expresa la propiedad, la consulta
no necesita filtrar por `uid` (no hay forma de "olvidar" el filtro) y la
regla se escribe una sola vez comparando `request.auth.uid` con `{uid}`.
`date` es `Timestamp` (no string) para ordenar y filtrar por rango.

| Pieza | Archivo |
|---|---|
| Mapper `toMap` / `fromMap` (valores seguros si falta un campo) | `lib/features/wallet/data/mappers/movement_firestore_mapper.dart` |
| Contrato con `watchSummary()` | `lib/features/wallet/domain/repositories/wallet_repository.dart` |
| Stream local (`StreamController.broadcast`) | `lib/features/wallet/data/repositories/in_memory_wallet_repository.dart` |
| Repositorio Firestore (`snapshots()`, `orderBy('date', descending: true)`, espera la sesión) | `lib/features/wallet/data/repositories/firestore_wallet_repository.dart` |
| Selección Firestore / memoria | `lib/app.dart`, `lib/main.dart` |
| `StreamBuilder` sobre `watchSummary()` («En vivo · N movimientos») | `lib/features/wallet/presentation/widgets/live_sync_badge.dart` |
| Recarga al cambiar de usuario | `lib/features/wallet/presentation/widgets/session_data_listener.dart` |

### Reglas (`firestore.rules`) y matriz de acceso

Solo el dueño (`request.auth.uid == uid`) lee y escribe; cada escritura debe
tener exactamente los cinco campos con su tipo y rango; todo lo demás está
cerrado (`allow read, write: if false`).

| Operación | Dueño (A) | Otro usuario (B) | Sin sesión |
|---|---|---|---|
| Leer su colección | Permitido | Denegado | Denegado |
| Crear movimiento válido | Permitido | Denegado | Denegado |
| Crear con datos inválidos (monto 0, campo extra, tipo o título inválido) | Denegado | Denegado | Denegado |
| Actualizar | Permitido | Denegado | Denegado |
| Eliminar | Permitido | Denegado | Denegado |

Verificación reproducible contra el emulador (crea dos usuarios desechables,
evalúa las reglas reales con sus ID tokens y no guarda claves):

```bash
firebase emulators:start --only auth,firestore     # en otra terminal
python tool/verify_firestore_rules.py               # 29/29 casos coinciden
```

Con un proyecto real: `firebase deploy --only firestore:rules,firestore:indexes`
y repetir los casos en el simulador de reglas de la consola.

### Índices y caché

- Las consultas de un campo (`orderBy('date')`) usan índices automáticos.
- `firestore.indexes.json` declara el índice compuesto `type ASC, date DESC`
  para filtrar por tipo y ordenar por fecha.
- **Índice ≠ caché.** El índice acelera la consulta en el servidor. La caché
  (persistencia sin conexión, activa por defecto en Android) guarda los
  documentos en el dispositivo: `snapshots()` emite primero lo que hay en
  caché y las escrituras sin red quedan pendientes hasta sincronizar. La
  caché no reemplaza a las reglas: se evalúan cuando la operación llega al
  servidor.

### Retos de la Sesión 5

| Reto | Decisión | Pruebas |
|---|---|---|
| 1. Rango de fechas | `watchMonth(DateTime month)` con `MonthRange` semiabierto `[día 1, día 1 del mes siguiente)`; Firestore: `where('date', >=)`, `where('date', <)` y `orderBy('date', descending: true)`. Rango y orden sobre el mismo campo usan el índice automático de `date`; al combinarlo con `deletedAt == null` (Reto 2) se usa el compuesto `deletedAt ASC, date DESC`. | `test/s5_reto1_watch_month_test.dart` |
| 2. Borrado lógico | Campo `deletedAt` (Timestamp o `null`, escrito siempre para que `where('deletedAt', isNull: true)` lo encuentre). `softDelete(id)` solo actualiza `deletedAt`; `watchSummary` filtra activos y `watchTrash()` reconstruye la papelera con el mismo id. La regla permite el campo, exige que un alta nazca activa y valida el tipo. Los documentos anteriores al reto (sin `deletedAt`) requieren completar el campo una vez. | `test/s5_reto2_soft_delete_test.dart` |
| 3. Auditoría | `createdAt`, `updatedAt` (hora del servidor) y `createdBy` (uid). Alta con `toCreateMap` (`serverTimestamp`), edición con `update` + `toUpdateMap` (no envía `createdAt`/`createdBy`). La regla exige `createdBy == request.auth.uid`, `createdAt == request.time` al crear y que `createdAt`/`createdBy` no cambien al editar. **Por qué el cliente no puede cambiar `createdBy`:** el cliente es código que controla el usuario (se puede modificar o llamar a la API directamente); si la autoría la decidiera el cliente, cualquiera podría atribuir escrituras a otra persona. Solo la regla, con `request.auth.uid` verificado por Firebase, puede garantizarla. | `test/s5_reto3_audit_test.dart` |

Matriz ampliada verificada en el emulador (`tool/verify_firestore_rules.py`):
consulta por rango (dueño sí, otro no), papelera (dueño sí, otro no, alta ya
borrada no, `deletedAt` string no) y auditoría (sin auditoría no, `createdBy`
falso no, `createdAt` del cliente no, cambiar `createdAt`/`createdBy` no,
editar sin `updatedAt` no, editar conservándola sí).

### Pruebas de la Sesión 5

| Archivo | Casos |
|---|---|
| `test/movement_firestore_mapper_test.dart` | `toMap` (5 campos, `Timestamp`, sin `id`), `fromMap` reconstruye el id, valores seguros, entero → double |
| `test/in_memory_wallet_repository_test.dart` | estado inicial del stream, emisión tras cada cambio, varios oyentes |
| `test/s5_live_sync_badge_test.dart` | `StreamBuilder`: espera → datos en vivo → error |

### Lista de D3 (Sesión 5)

- [x] Colección por usuario operativa (emulador: usuarios A y B con datos separados).
- [x] Reglas escritas y probadas (29/29 casos con taller y retos).
- [x] Mapper y modelo documentados.
- [x] Repositorio con `snapshots()`.
- [x] Stream consumido por la interfaz (`StreamBuilder` y `MovementsBloc`).
- [x] Caché sin conexión explicada.
- [x] Índice compuesto declarado.
- [x] Aislamiento de dos usuarios.
- [x] Pruebas y `flutter analyze` en verde.
- [x] README y matriz de acceso.

## Sesión 4 — Navegación protegida con GoRouter (cierre de D2)

Rama `sesion-04`. `go_router ^18.1.3` reemplaza la navegación imperativa y
el `AuthGate`: el guardián (`redirect`) decide la pantalla según el estado
del `AuthBloc`.

### Tabla de rutas

| Ruta | Nombre | Acceso | Pantalla |
|---|---|---|---|
| `/splash` | `splash` | inicial | `SplashPage` (espera mientras se resuelve la sesión) |
| `/login` | `login` | pública | `LoginPage` |
| `/register` | `register` | pública | `RegisterPage` (se apila con `pushNamed`) |
| `/home` | `home` | privada, rama 1 del shell | `WalletHomePage` |
| `/profile` | `profile` | privada, rama 2 del shell | `ProfilePage` |
| `/settings` | `settings` | privada, rama 3 del shell (Reto 3) | `SettingsPage` |
| `/settings/:section` | `settings-section` | privada (Reto 3) | `SettingsSectionPage` (`tema`, `privacidad`, `acerca`) |
| `/movement/:id` | `movement` | privada, fuera del shell | `MovementDetailPage` |
| cualquier otra | — | — | `RouteErrorPage` (`errorBuilder`) |

Los paths solo aparecen en `core/router/app_routes.dart` y en el enrutador;
las pantallas navegan por nombre.

### Matriz de accesos (implementada en `AppRouter._redirect`)

| Estado | `/login` | `/register` | `/home` | `/profile` | `/movement/tx-001` | Ruta inválida |
|---|---|---|---|---|---|---|
| Sin sesión | Permitido | Permitido | → `/login`* | → `/login?from=/profile`** | → `/login?from=/movement/tx-001` | Error |
| Con sesión | → `/home` (o `from`) | → `/home` (o `from`) | Permitido | Permitido | Permitido | Error |
| Sesión expirada | Permitido + aviso | Permitido | → `/login` | → `/login` | → `/login` | Error |

\* `/home` no se guarda en `from` porque es el destino por defecto.
\*\* `from` se guarda al abrir una ruta privada sin sesión (enlace profundo) o cuando la sesión expira; tras un cierre voluntario se va a `/login` sin `from`, para que otra cuenta no herede la pantalla anterior.
`AuthInitial` lleva a `/splash` y `AuthLoading` conserva la ruta actual (no
desmonta un formulario en envío). Nunca se redirige a la misma ruta, así no
hay bucles. `from` solo acepta rutas internas que empiezan con `/` (no `//`):
evita redirecciones abiertas.

### `refreshListenable`

GoRouter vuelve a evaluar `redirect` cuando su `refreshListenable` notifica.
`GoRouterRefreshStream` adapta `authBloc.stream` a un `ChangeNotifier`: cada
estado nuevo dispara la evaluación y la suscripción se cancela en `dispose`.
El enrutador se crea una vez en el `State` de la raíz (debajo de los
providers) y no en `build`, para no perder la pila al cambiar el tema.

### `go`, `push` y `pop`

| Método | Efecto | Uso en la app |
|---|---|---|
| `go` / `goNamed` | Reemplaza la ubicación completa (no apila) | Página de error → inicio, ajustes → sección, registro abierto por URL → login |
| `push` / `pushNamed` | Apila una pantalla sobre la actual | Login → registro, billetera → detalle |
| `pop` | Vuelve a la pantalla anterior de la pila | Botón volver del registro y del detalle |

### Pruebas de navegación (`test/navigation_test.dart`)

1. Sin sesión, `/home` redirige a `/login`.
2. Con sesión, `/login` redirige a `/home`.
3. El cierre desde el perfil vuelve al login.
4. `/movement/tx-001` abre el detalle (y un id inexistente muestra el estado vacío).
5. Una ruta inexistente muestra la página de error con salida al inicio.

### Retos de la Sesión 4

| Reto | Decisión | Pruebas |
|---|---|---|
| 1. Enlace profundo | Esquema `wallet://unsaac/...` en `AndroidManifest.xml` (`flutter_deeplinking_enabled`). Sin sesión el guardián envía a `/login?from=/movement/tx-001` y, tras autenticarse, abre el detalle pedido. Probado con `adb shell am start -a android.intent.action.VIEW -d "wallet://unsaac/movement/tx-001"`. | `test/s4_reto1_deep_link_test.dart` |
| 2. Sesión expirada | `authStateChanges` emite `null` en `/profile` → `/login?from=/profile`, SnackBar «Tu sesión expiró» con «Volver a iniciar sesión»; al volver a entrar regresa al perfil. El cierre voluntario muestra «Cerraste sesión correctamente.». El token no se guarda: lo custodia y renueva el SDK. | `test/s4_reto2_expired_navigation_test.dart` |
| 3. Ajustes con parámetro | Tercera rama `/settings` con subruta `:section` validada por `SettingsSection.tryParse` (lista cerrada); un valor desconocido muestra «Sección no válida» con salida. `StatefulShellRoute.indexedStack` conserva la pila de las tres ramas. | `test/s4_reto3_settings_route_test.dart` |

### Errores frecuentes de la Sesión 4

| Síntoma | Causa | Corrección |
|---|---|---|
| La app parpadea entre login y home | Bucle en `redirect` | Cada estado con una salida distinta; devolver `null` si ya está en destino |
| `GoRouter.of(context)` lanza excepción | Contexto por encima de `MaterialApp.router` | Usar el contexto de una pantalla |
| Se pierde la pestaña al cambiar el tema | Enrutador creado en `build` | Crearlo en `initState` del `State` raíz |
| `ProviderNotFoundException` al crear el enrutador | Enrutador fuera de `MultiBlocProvider` | Crearlo debajo de los providers |
| `push` no vuelve con el botón | Falta `context.pop` | `BackButton(onPressed: context.pop)` |

### Lista de D2

- [x] Registro, acceso y cierre funcionan (Firebase Emulator Suite y modo local).
- [x] Sesión persistente al reiniciar.
- [x] Rutas protegidas con `redirect`.
- [x] `refreshListenable` conectado al `AuthBloc`.
- [x] Shell con navegación inferior (tres ramas).
- [x] Detalle con parámetro.
- [x] Página de error.
- [x] Cinco pruebas de navegación.
- [x] Suite completa y `flutter analyze` en verde.
- [x] README, matriz de accesos y sin credenciales.

## Sesión 3 — Autenticación con Firebase y AuthBloc (avance de D2)

Rama `sesion-03`. Se agregó la característica `features/auth` con la misma
regla de dependencia que la billetera.

| Pieza | Decisión |
|---|---|
| Dominio | `AuthUser` (uid, correo, nombre) sin depender de `firebase_auth`; `AuthRepository` como contrato; `AuthException` con un `AuthFailureReason` y un mensaje estable (`AuthMessages`). |
| Datos | `FirebaseAuthRepository` (usa `userChanges()`, traduce `FirebaseAuthException` con `mapFirebaseAuthCode`) e `InMemoryAuthRepository` (modo local con las mismas reglas). |
| Bloc | `AuthBloc` con eventos y estados sellados. `AuthStarted` conecta `authStateChanges` con `emit.forEach`: la sesión persistida se restaura sin guardar nada en la app. Un cierre fallido conserva la sesión y muestra el error. |
| Interfaz | `AuthGate` decide entre `LoginPage` y `WalletHomePage`; su `buildWhen` ignora `AuthLoading` para no desmontar el formulario. Los mensajes llegan por un `BlocListener`. |
| Seguridad | Acceso fallido con mensaje genérico (`user-not-found` y `wrong-password` → «Correo o contraseña incorrectos»); la contraseña nunca se guarda en estados ni se imprime en `toString`. |

### Proveedor y modos de ejecución

| Modo | Cómo se activa | Uso |
|---|---|---|
| Firebase real | `flutterfire configure` (genera `firebase_options.dart`) y habilitar **Email/Password** en *Authentication → Sign-in method* | Producción / entrega con proyecto propio |
| Firebase Emulator Suite | `firebase emulators:start` (usa `firebase.json`, proyecto `demo-wallet-unsaac`) y `--dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2` | Pruebas manuales con el SDK real sin credenciales |
| Local | Sin configuración | Demostración: `estudiante@unsaac.edu.pe` / `wallet123`. **No es autenticación real.** |

El tráfico sin TLS solo se permite hacia `10.0.2.2`, `localhost` y
`127.0.0.1` (`res/xml/network_security_config.xml`), para el emulador.

### Retos de la Sesión 3

| Reto | Decisión | Pruebas |
|---|---|---|
| 1. Recuperar contraseña | `sendPasswordResetEmail` en el contrato y las implementaciones; `AuthPasswordResetRequested`; enlace «¿Olvidaste tu contraseña?» con diálogo precargado. Éxito y «usuario no encontrado» muestran el mismo mensaje genérico. | `test/s3_reto1_password_reset_test.dart` |
| 2. Nombre para mostrar | `updateDisplayName`; `AuthDisplayNameChanged` emite un `AuthAuthenticated` nuevo sin pasar por `AuthLoading`; `UserBar` (avatar con inicial, nombre y correo) con `BlocSelector`. **Nombre vacío:** tras `trim` se borra el nombre (`null`) y se muestra la parte local del correo; el uid nunca cambia. | `test/s3_reto2_display_name_test.dart` |
| 3. Expiración | `AuthUnauthenticated(message, sessionExpired, lastEmail)`. Un `null` del stream con estado `AuthAuthenticated` es una expiración (el cierre voluntario pasa antes por `AuthLoading`). SnackBar con «Volver a iniciar sesión», correo precargado y foco en la contraseña. **No se guarda el token:** el SDK lo custodia y lo renueva en almacenamiento seguro; copiarlo duplicaría la fuente de verdad y expondría un secreto ante backups o malware. | `test/s3_reto3_session_expired_test.dart` |

### Errores frecuentes de la Sesión 3

| Síntoma | Causa | Corrección |
|---|---|---|
| `[core/no-app]` | Se usa `FirebaseAuth.instance` antes de `initializeApp` | Inicializar en `main` y elegir el repositorio según `FirebaseStatus` |
| `CONFIGURATION_NOT_FOUND` / `operation-not-allowed` | Proveedor Email/Password deshabilitado | Habilitarlo en la consola |
| `Cleartext HTTP traffic not permitted` | Android bloquea HTTP hacia el emulador | `network_security_config.xml` solo para hosts locales |
| El login vuelve a la pantalla de espera en cada envío | El gate reconstruye con `AuthLoading` | `buildWhen: current is! AuthLoading` |
| Las pruebas inicializan Firebase | El bloc depende del SDK | Probar con `FakeAuthRepository` |

### Lista de D2 parcial

- [x] Registro, acceso y cierre con Firebase (Emulator Suite) y en modo local.
- [x] La sesión persiste al reiniciar la app (`authStateChanges`).
- [x] `AuthGate` muestra login o billetera según el estado.
- [x] Errores con mensajes comprensibles y genéricos.
- [x] Pruebas del bloc (`auth_bloc_test.dart`) y de widget (`auth_widget_test.dart`).
- [x] `flutter analyze` y `flutter test` en verde.
- [x] README con configuración y modo local.
- [x] Sin contraseñas, tokens ni credenciales en el repositorio.

## Retos de la Sesión 1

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
│   ├── config/               # FirebaseBootstrap, FirebaseStatus, emulador
│   ├── router/               # S4: AppRoutes, AppRouter, refresh stream,
│   │                         # ShellScaffold, RouteErrorPage
│   ├── theme/                # ThemeState, ThemeCubit, ThemePreferences,
│   │                         # AppTheme, SeedColors
│   └── utils/                # MoneyFormat, máscara de importes
└── features/
    ├── auth/                 # S3: AuthUser, AuthRepository, AuthBloc,
    │                         # LoginPage, RegisterPage, ProfilePage (S4)
    ├── settings/             # S4 Reto 3: SettingsSection y páginas
    └── wallet/
        ├── domain/           # Movement, WalletSummary, WalletRepository
        ├── data/             # InMemoryWalletRepository, FlakyWalletRepository
        └── presentation/
            ├── blocs/        # MovementsBloc (S2)
            ├── cubit/        # PrivacyCubit
            ├── pages/        # WalletHomePage
            └── widgets/      # BalanceCard, MovementTile, MovementEditDialog…
```

Regla de dependencia: `presentation → domain ← data`. Diagrama en
[`docs/arquitectura.md`](docs/arquitectura.md).

## Capturas

Ver la carpeta [`docs/capturas/`](docs/capturas/).

## Referencias

- Angelov, F. (2026). *flutter_bloc* (Versión 9.1.1) [Software]. https://pub.dev/packages/flutter_bloc
- Bloc Library. (2026). *Bloc library documentation*. https://bloclibrary.dev/
- Firebase. (2026). *Firebase Authentication documentation*. https://firebase.google.com/docs/auth
- Firebase. (2026). *cloud_firestore* (Versión 7.1.0) [Software]. https://pub.dev/packages/cloud_firestore
- Firebase. (2026). *Cloud Firestore security rules*. https://firebase.google.com/docs/firestore/security/get-started
- Firebase. (2026). *Firebase Local Emulator Suite*. https://firebase.google.com/docs/emulator-suite
- Flutter Team. (2026). *go_router* (Versión 18.1.3) [Software]. https://pub.dev/packages/go_router
- Google. (2026). *Flutter documentation*. https://docs.flutter.dev/
- OWASP Foundation. (2026). *Authentication cheat sheet*. https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html
- Shared Preferences. (2026). *shared_preferences* (Versión 2.5.6) [Software]. https://pub.dev/packages/shared_preferences
