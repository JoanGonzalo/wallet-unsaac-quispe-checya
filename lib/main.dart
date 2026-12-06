import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_bootstrap.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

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

  final themePreferences = SharedPreferencesThemePreferences(
    await SharedPreferences.getInstance(),
  );

  runApp(
    WalletApp(
      firebaseStatus: firebaseStatus,
      themePreferences: themePreferences,
      initialThemeMode: themePreferences.loadMode(),
      initialSeedColor: themePreferences.loadSeedColor(),
      repository: _buildRepository(),
    ),
  );
}

/// Opciones de demostración para capturar evidencias:
///
/// ```bash
/// flutter run --dart-define=DEMO_LATENCY_MS=4000     # ver el estado de carga
/// flutter run --dart-define=DEMO_FAILURES=1          # falla la carga inicial
/// flutter run --dart-define=DEMO_WRITE_FAILURES=1    # falla la 1.ª escritura
/// ```
///
/// Sin `--dart-define` la app se comporta como en el taller.
const int _demoLatencyMs = int.fromEnvironment(
  'DEMO_LATENCY_MS',
  defaultValue: 350,
);
const int _demoFailures = int.fromEnvironment('DEMO_FAILURES');
const int _demoWriteFailures = int.fromEnvironment('DEMO_WRITE_FAILURES');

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
