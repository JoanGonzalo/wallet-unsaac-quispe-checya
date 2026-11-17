import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Error simulado de la fuente de datos.
class WalletDataException implements Exception {
  const WalletDataException(this.message);

  final String message;

  @override
  String toString() => 'WalletDataException: $message';
}

/// Decorador de demostración que falla las primeras [failures] consultas y
/// luego delega en [inner] (Reto 3).
///
/// Sirve para evidenciar el estado de error y el reintento en el emulador:
/// `flutter run --dart-define=DEMO_FAILURES=1`.
class FlakyWalletRepository implements WalletRepository {
  FlakyWalletRepository(
    this.inner, {
    this.failures = 1,
    this.failureDelay = const Duration(milliseconds: 600),
  });

  final WalletRepository inner;
  final int failures;

  /// Tiempo que tarda en fallar, para que el estado de carga sea visible.
  final Duration failureDelay;
  int _calls = 0;

  @override
  Future<WalletSummary> loadSummary() async {
    _calls++;
    if (_calls <= failures) {
      await Future<void>.delayed(failureDelay);
      throw const WalletDataException(
        'Sin conexión con el servidor (simulado)',
      );
    }
    return inner.loadSummary();
  }
}
