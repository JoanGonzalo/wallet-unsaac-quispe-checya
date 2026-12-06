import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Error simulado de la fuente de datos.
class WalletDataException implements Exception {
  const WalletDataException(this.message);

  final String message;

  @override
  String toString() => 'WalletDataException: $message';
}

/// Decorador de demostración que falla las primeras [failures] operaciones
/// y luego delega en [inner].
///
/// Sirve para evidenciar el estado de error y el reintento en el emulador:
/// `flutter run --dart-define=DEMO_FAILURES=1` (falla la carga) o
/// `--dart-define=DEMO_WRITE_FAILURES=1` (falla la primera escritura).
class FlakyWalletRepository implements WalletRepository {
  FlakyWalletRepository(
    this.inner, {
    this.failures = 1,
    this.writeFailures = 0,
    this.failureDelay = const Duration(milliseconds: 600),
  });

  final WalletRepository inner;

  /// Lecturas que fallan antes de responder bien.
  final int failures;

  /// Escrituras (alta, baja, limpieza) que fallan antes de responder bien.
  final int writeFailures;

  /// Tiempo que tarda en fallar, para que el estado de carga sea visible.
  final Duration failureDelay;
  int _reads = 0;
  int _writes = 0;

  Future<Never> _fail() async {
    await Future<void>.delayed(failureDelay);
    throw const WalletDataException('Sin conexión con el servidor (simulado)');
  }

  Future<WalletSummary> _write(Future<WalletSummary> Function() op) {
    _writes++;
    if (_writes <= writeFailures) return _fail();
    return op();
  }

  /// Sesión 6: el bloc lee con `watchSummary`, así que las primeras
  /// [failures] suscripciones fallan (estado de error + reintento).
  @override
  Stream<WalletSummary> watchSummary() {
    _reads++;
    if (_reads <= failures) return Stream.fromFuture(_fail());
    return inner.watchSummary();
  }

  @override
  Stream<WalletSummary> watchMonth(DateTime month) => inner.watchMonth(month);

  @override
  Future<WalletSummary> softDelete(String movementId) =>
      _write(() => inner.softDelete(movementId));

  @override
  Stream<List<Movement>> watchTrash() => inner.watchTrash();

  @override
  Future<WalletSummary> restore(String movementId) =>
      _write(() => inner.restore(movementId));

  @override
  Future<WalletSummary> loadSummary() {
    _reads++;
    if (_reads <= failures) return _fail();
    return inner.loadSummary();
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) =>
      _write(() => inner.addMovement(movement));

  @override
  Future<WalletSummary> updateMovement(Movement movement) =>
      _write(() => inner.updateMovement(movement));

  @override
  Future<WalletSummary> removeMovement(String movementId) =>
      _write(() => inner.removeMovement(movementId));

  @override
  Future<WalletSummary> clearMovements() => _write(inner.clearMovements);
}
