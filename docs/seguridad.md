# Revisión de seguridad, reglas y ofuscación — Sesión 9 (D5)

**Proyecto:** Wallet UNSAAC (`IF616BIN`, UNSAAC 2026-II)  
**Estándares de referencia:** Firebase Security Checklist (Google, 2026) y OWASP MASVS (2026)

## 1. Checklist de seguridad

| # | Control (Firebase / OWASP MASVS) | Estado | Evidencia verificada |
|---|---|---|---|
| 1 | Reglas de Firestore sin modo de prueba (`allow read, write: if false` por defecto) | Cumple | `firestore.rules` líneas 60–63 y `test/s9_reto1_firestore_rules_test.dart` |
| 2 | Aislamiento estricto por usuario (`request.auth != null && request.auth.uid == uid`) | Cumple | `30/30` casos aprobados en Firebase Local Emulator Suite (`tool/verify_firestore_rules.py`) |
| 3 | Validación de esquema, tipos, rangos (`amount > 0`) y auditoría (`createdBy`, `createdAt`, `updatedAt`) | Cumple | `isValidMovement`, `hasCreationAudit`, `keepsAudit` en `firestore.rules` |
| 4 | Claves y URLs inyectadas exclusivamente con `--dart-define` (`String.fromEnvironment`) | Cumple | `lib/core/config/api_config.dart`; `openMeteoApiKey` y `authServiceApiKey` vacíos por defecto |
| 5 | Sin secretos en el árbol de trabajo ni en el historial Git | Cumple | `python tool/scan_secrets.py`: 199 archivos y 84 commits escaneados, **0 hallazgos** |
| 6 | `.gitignore` protege credenciales de Firebase y firma Android | Cumple | Excluye `google-services.json`, `GoogleService-Info.plist`, `key.properties`, `*.jks`, `*.keystore`, `serviceAccountKey.json` |
| 7 | Sin exposición de contraseñas ni tokens en estados, logs o `toString()` | Cumple | `AuthLoginRequested.toString()` enmascara contraseña (`******`); `OpenMeteoWeatherRepository.toString()` omite `_apiKey` |
| 8 | Mensajes de autenticación sin enumeración de usuarios | Cumple | `user-not-found` y `wrong-password` comparten mensaje genérico (`AuthMessages.invalidCredentials`) |
| 9 | Caché local (`SharedPreferences`) libre de secretos | Cumple | `SharedPreferencesWeatherCache` guarda solo clima público (`test/s7_reto2_weather_cache_test.dart`) |
| 10 | Exportación CSV libre de PII y credenciales | Cumple | `DashboardCsvExporter` exporta solo agregados (`categoria,movimientos,total_pen`) |
| 11 | Tráfico sin TLS restringido solo a emulador local | Cumple | `network_security_config.xml` limita cleartext a `10.0.2.2`, `localhost`, `127.0.0.1` |
| 12 | Compilación release ofuscada con símbolos separados | Cumple | `flutter build apk --release --obfuscate --split-debug-info=build/symbols` verificado |

## 2. Verificación automatizada de reglas (Reto 1)

Se ejecutó la suite automatizada de 30 casos contra **Firebase Local Emulator Suite** sin tocar ningún proyecto de producción:

```bash
firebase emulators:exec --only auth,firestore "python tool/verify_firestore_rules.py"
```

- **Resultado:** `30/30 casos coinciden con la matriz` (dueño A permitido, usuario B denegado con `403`, sin sesión denegado, monto `0`/campo extra/tipo inválido/título vacío denegados, papelera y auditoría verificadas).
- Complementariamente, `test/s9_reto1_firestore_rules_test.dart` valida estáticamente las cláusulas obligatorias en `flutter test`.
- **Requisitos para `@firebase/rules-unit-testing`:** Node.js ≥ 18, Java 17 (JDK) y Firebase CLI (`firebase-tools`). A diferencia de la prueba manual en la consola de Firebase, la verificación en emulador es reproducible en CI/CD y nunca modifica datos reales.

## 3. Escaneo de secretos (Reto 3)

```bash
python tool/scan_secrets.py
```

- Escanea `199` archivos rastreados y `84` commits del historial completo buscando archivos prohibidos (`google-services.json`, `key.properties`, `*.jks`, `.env`, etc.) y patrones de llaves reales (Google API keys `AIza...`, PEM private keys, GitHub/AWS tokens, JWT).
- **Resultado:** `0` hallazgos. Ante cualquier exposición futura, el protocolo es: (1) revocar y rotar la credencial inmediatamente en el proveedor, (2) eliminarla del historial con `git filter-repo` y (3) reinyectarla solo vía `--dart-define` o secretos de CI.

## 4. Ofuscación y símbolos de depuración (Paso 12)

```bash
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

- La ofuscación renombra identificadores Dart en el binario AOT para dificultar la ingeniería inversa (MASVS-RESILIENCE).
- **Nota crítica:** la ofuscación **no reemplaza** las reglas de Firestore ni oculta secretos embebidos en el cliente; la seguridad real vive en el servidor y en reglas verificadas.
- Los archivos de símbolos generados en `build/symbols/` (`app.android-*.symbols`) se conservan fuera de Git (ignorados por `/build/` y `app.*.symbols` en `.gitignore`) para simbolizar stack traces de producción con `flutter symbolize`.

## 5. Revisión por pares y hallazgos priorizados (Paso 14)

Se aplicó la lista de verificación de seguridad, pruebas y rendimiento priorizando en el orden de la guía (*seguridad/crashes → pruebas inestables → rendimiento*):

| Prioridad | Categoría | Hallazgo detectado | Acción aplicada / Plan de cierre | Estado |
|---|---|---|---|---|
| **P1 (Alta)** | Seguridad | Verificar que `OpenMeteoWeatherRepository` no filtre `_apiKey` en logs ni reintente códigos `403` | Sobrescrito `toString()` sin clave y separado `403` (`forbidden`) sin reintento (`test/s7_reto3_authenticated_service_test.dart`) | Resuelto |
| **P2 (Media)** | Integración / Pruebas | `integration_test/app_test.dart` requiere un dispositivo o emulador Android conectado para ejecutarse extremo a extremo | Documentado en README y `docs/informe_rendimiento.md`; pendiente ejecutar `flutter test integration_test/app_test.dart` sobre dispositivo físico Android en laboratorio | Documentado |
| **P3 (Baja)** | Rendimiento | Evaluar si `DashboardCalculator.build` necesita `compute` y si las gráficas requieren aislamiento de repintado | Medido con benchmark real (`9.07 ms` para 10 000 movs): se descarta `compute` y se añade `RepaintBoundary` alrededor de las 3 gráficas | Resuelto |
