import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Repositorio que falla en todas las operaciones. Sirve para probar los
/// estados de error sin depender de la red ni de Firebase.
class FailingWalletRepository implements WalletRepository {
  const FailingWalletRepository();

  static Never _fail() => throw Exception('Servicio no disponible');

  @override
  Future<WalletSummary> loadSummary() async => _fail();

  @override
  Stream<WalletSummary> watchSummary() =>
      Stream.error(Exception('Servicio no disponible'));

  @override
  Stream<WalletSummary> watchMonth(DateTime month) => watchSummary();

  @override
  Future<WalletSummary> softDelete(String movementId) async => _fail();

  @override
  Stream<List<Movement>> watchTrash() =>
      Stream.error(Exception('Servicio no disponible'));

  @override
  Future<WalletSummary> restore(String movementId) async => _fail();

  @override
  Future<WalletSummary> addMovement(Movement movement) async => _fail();

  @override
  Future<WalletSummary> updateMovement(Movement movement) async => _fail();

  @override
  Future<WalletSummary> removeMovement(String movementId) async => _fail();

  @override
  Future<WalletSummary> clearMovements() async => _fail();
}
