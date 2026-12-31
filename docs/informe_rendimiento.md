# Informe de rendimiento — Sesión 9 (D5)

**Proyecto:** Wallet UNSAAC (`IF616BIN`, UNSAAC 2026-II)  
**Entorno de medición:** Windows 11 Pro (`x86_64`), Flutter 3.47.8 · Dart 3.13.7  
**Herramientas ejecutadas:** `dart run tool/benchmark_dashboard.dart`, `flutter test --coverage`, análisis estático del árbol de widgets

## 1. Flujo analizado

1. Apertura de la pestaña **Panel** (`/dashboard`) con cálculo agregado en `DashboardCalculator.build` (totales, distribución por categoría, barras mensuales, serie diaria acumulada y comparación mensual).
2. Cambio interactivo de filtros (`Todos` → `Ingresos` → `Egresos` y rango de fechas) en `DashboardPage`.
3. Desplazamiento y filtrado en tiempo real de movimientos en `WalletHomePage`.

## 2. Benchmark reproducible de `DashboardCalculator.build` (Reto 2)

Se ejecutó `dart run tool/benchmark_dashboard.dart` sobre colecciones sintéticas deterministas de **1 000** y **10 000 movimientos** (12 meses, 7 categorías), con calentamiento previo del JIT, 10 corridas síncronas en hilo principal y 5 corridas en un isolate separado mediante `Isolate.run` (mecanismo subyacente de `compute`):

| Volumen (`N`) | Hilo principal (promedio) | Hilo principal (máx.) | `Isolate.run` (promedio) | `Isolate.run` (máx.) | Resultados idénticos |
|---:|---:|---:|---:|---:|---|
| 1 000 movimientos | **8.03 ms** | 10.94 ms | 8.47 ms | 14.60 ms | Sí (`true`) |
| 10 000 movimientos | **9.07 ms** | 10.67 ms | 11.38 ms | 12.66 ms | Sí (`true`) |

### Decisión basada en números sobre `compute` / `Isolate.run`

- El presupuesto de un frame a 60 fps es **16.67 ms**. Incluso con **10 000 movimientos**, `DashboardCalculator.build` en el hilo principal promedia **9.07 ms** (máximo `10.67 ms`), por debajo del umbral de jank.
- Despachar la lista al isolate con `Isolate.run` incrementa la latencia promedio en **+2.31 ms** (11.38 ms) debido al costo de arranque del isolate y copia del grafo de objetos.
- **Decisión:** **no aplicar `compute` prematuramente** para el rango real de una billetera universitaria (< 10 000 registros). Se documenta el umbral: solo se justificaría migrar a un worker isolate persistente si el historial supera ~25 000 registros o si se incorporan regresiones/series estadísticas costosas.

## 3. Optimizaciones aplicadas con criterio

| Técnica | Ubicación | Justificación técnica |
|---|---|---|
| `const` en widgets estáticos | `ShellScaffold`, `WeatherCard`, `ExchangeRateCard`, `DashboardPage` | Evita reconstrucciones y asignaciones de memoria innecesarias. |
| `BlocSelector` y `buildWhen` | `WalletHomePage` (`BalanceCard`, `SyncIndicator`, `MovementSearchBar`) | Filtrar o buscar en la lista no reconstruye la tarjeta de saldo ni la cabecera. |
| `ListView.builder` + `ValueKey(movement.id)` | `WalletHomePage` | Construcción perezosa de filas y reconciliación estable por identidad del documento (no por índice). |
| `RepaintBoundary` alrededor de gráficas | `DashboardPage` (`_CategoryChart`, `_MonthlyChart`, `_CumulativeBalanceChart`) | Aísla la capa de trazado `CustomPainter` de `fl_chart` para que la interacción con chips/filtros o desplazamiento no repinte innecesariamente las demás gráficas. |
| Agregación previa en dominio | `DashboardCalculator.build` | Las gráficas reciben únicamente `CategoryTotal`, `MonthlyTotal` y `DailyBalancePoint` (decenas de puntos), nunca la lista cruda de movimientos. |

## 4. Limitaciones declaradas

- El emulador Android (`Pixel_10`, Android 17 API 37) presentó bloqueo del hilo QEMU/WHPX en la sesión de terminal sin escritorio interactivo, por lo que no se realizó una grabación interactiva en vivo de **DevTools Performance (`flutter run --profile`)** sobre dispositivo físico/emulador en esta sesión.
- Para compensar con evidencia cuantitativa verificable, se ejecutó el benchmark reproducible en Dart VM (`tool/benchmark_dashboard.dart`), se verificó la compilación AOT release ofuscada Android (`flutter build apk --release --obfuscate`) y se deja el procedimiento paso a paso listo para repetir en laboratorio con dispositivo físico (`flutter run --profile` → DevTools Performance → grabar cambio de filtro en `/dashboard`).
