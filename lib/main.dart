import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_bootstrap.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/weather/data/weather_cache.dart';

/// Punto de entrada de Wallet UNSAAC.
///
/// Orden obligatorio:
/// 1. `WidgetsFlutterBinding.ensureInitialized()` habilita los canales de
///    plataforma antes de tocar servicios nativos (Firebase, preferencias).
/// 2. La inicialización de Firebase se intenta antes de `runApp`, pero nunca
///    bloquea el arranque.
/// 3. Se lee el modo de tema guardado (Reto 1). Leerlo aquí garantiza que el
///    primer frame ya se pinta con el tema correcto, sin parpadeo.
/// 4. `runApp` construye el árbol de widgets.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseStatus = await FirebaseBootstrap.initialize();

  final prefs = await SharedPreferences.getInstance();
  final themePreferences = SharedPreferencesThemePreferences(prefs);
  final weatherCache = SharedPreferencesWeatherCache(prefs);

  runApp(
    WalletApp(
      firebaseStatus: firebaseStatus,
      themePreferences: themePreferences,
      weatherCache: weatherCache,
      initialThemeMode: themePreferences.loadMode(),
      initialSeedColor: themePreferences.loadSeedColor(),
      // Sesión 5: con Firebase listo (proyecto real o emulador) la app usa
      // Firestore; las opciones de demostración fuerzan el modo en memoria.
      repository: firebaseStatus.isReady && !_demoOverrides
          ? null
          : _buildRepository(),
      authRepository: _demoSessionTtlS > 0 && !firebaseStatus.isReady
          ? InMemoryAuthRepository(
              sessionTtl: const Duration(seconds: _demoSessionTtlS),
            )
          : null,
    ),
  );
}

/// Opciones de demostración para capturar evidencias:
///
/// ```bash
/// flutter run --dart-define=DEMO_LATENCY_MS=4000     # ver el estado de carga
/// flutter run --dart-define=DEMO_FAILURES=1          # falla la carga inicial
/// flutter run --dart-define=DEMO_WRITE_FAILURES=1    # falla la 1.ª escritura
/// flutter run --dart-define=DEMO_SESSION_TTL_S=20    # la sesión expira
/// ```
///
/// Sin `--dart-define` la app se comporta como en el taller.
const int _demoLatencyMs = int.fromEnvironment(
  'DEMO_LATENCY_MS',
  defaultValue: 350,
);
const int _demoFailures = int.fromEnvironment('DEMO_FAILURES');
const int _demoWriteFailures = int.fromEnvironment('DEMO_WRITE_FAILURES');

/// Reto 3 (S3): `--dart-define=DEMO_SESSION_TTL_S=20` hace expirar la sesión
/// local a los 20 s para ver el aviso de expiración.
const int _demoSessionTtlS = int.fromEnvironment('DEMO_SESSION_TTL_S');

/// `true` si se pidió alguna opción de demostración del repositorio.
bool get _demoOverrides =>
    _demoFailures > 0 ||
    _demoWriteFailures > 0 ||
    const bool.hasEnvironment('DEMO_LATENCY_MS');

WalletRepository _buildRepository() {
  const latency = Duration(milliseconds: _demoLatencyMs);
  final WalletRepository repository = InMemoryWalletRepository(
    latency: latency,
  );
  return _demoFailures > 0 || _demoWriteFailures > 0
      ? FlakyWalletRepository(
          repository,
          failures: _demoFailures,
          writeFailures: _demoWriteFailures,
          failureDelay: latency,
        )
      : repository;
}
