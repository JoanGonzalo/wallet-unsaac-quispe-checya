import 'dart:async';

import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Implementación de demostración con datos en memoria.
///
/// Simula latencia de red para que la interfaz muestre un estado de carga real.
/// No guarda cambios en disco: los datos se reinician al cerrar la aplicación.
/// Esta clase es la única que conoce el almacenamiento; el bloc solo ve el
/// contrato [WalletRepository].
class InMemoryWalletRepository implements WalletRepository {
  InMemoryWalletRepository({
    this.latency = const Duration(milliseconds: 350),
    List<Movement>? movements,
    DateTime Function()? clock,
    this.ownerId = 'local-user',
  }) : _movements = List<Movement>.of(movements ?? _demoMovements),
       _clock = clock ?? DateTime.now;

  /// Reto 3 (S5): autor que se registra en `createdBy` en el modo local.
  final String ownerId;

  /// Reloj inyectable para fechar el borrado lógico en pruebas.
  final DateTime Function() _clock;

  final Duration latency;

  /// Lista propia y mutable. Se copia la semilla para no modificar la lista
  /// de demostración ni la que recibe una prueba.
  final List<Movement> _movements;

  /// Sesión 5: difunde cada cambio a todos los oyentes (base del modo local
  /// y de las pruebas sin Firebase).
  final _changes = StreamController<WalletSummary>.broadcast();

  @override
  Stream<WalletSummary> watchSummary() async* {
    yield _snapshot();
    yield* _changes.stream;
  }

  @override
  Stream<WalletSummary> watchMonth(DateTime month) {
    final range = MonthRange(month);
    return watchSummary().map((summary) {
      final inMonth =
          summary.movements.where((m) => range.contains(m.date)).toList()
            ..sort((a, b) => b.date.compareTo(a.date));
      return WalletSummary(movements: List<Movement>.unmodifiable(inMonth));
    });
  }

  @override
  Future<WalletSummary> softDelete(String movementId) async {
    await _simulateNetwork();
    final index = _movements.indexWhere(
      (m) => m.id == movementId && !m.isDeleted,
    );
    if (index != -1) {
      final now = _clock();
      _movements[index] = _movements[index]
          .markDeleted(now)
          .withAudit(updatedAt: now);
    }
    return _publish();
  }

  @override
  Future<WalletSummary> restore(String movementId) async {
    await _simulateNetwork();
    final index = _movements.indexWhere(
      (m) => m.id == movementId && m.isDeleted,
    );
    if (index != -1) {
      _movements[index] = _movements[index].restored().withAudit(
        updatedAt: _clock(),
      );
    }
    return _publish();
  }

  @override
  Stream<List<Movement>> watchTrash() =>
      watchSummary().map((_) => _trash()).distinct(_sameIds);

  List<Movement> _trash() {
    final deleted = _movements.where((m) => m.isDeleted).toList()
      ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));
    return List<Movement>.unmodifiable(deleted);
  }

  static bool _sameIds(List<Movement> a, List<Movement> b) =>
      a.length == b.length &&
      [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((same) => same);

  /// Emite el estado nuevo y lo devuelve (para las operaciones de escritura).
  WalletSummary _publish() {
    final summary = _snapshot();
    _changes.add(summary);
    return summary;
  }

  /// Libera el controlador (pruebas).
  Future<void> dispose() => _changes.close();

  @override
  Future<WalletSummary> loadSummary() async {
    await _simulateNetwork();
    return _snapshot();
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    await _simulateNetwork();
    final now = _clock();
    // Reto 3 (S5): auditoría también en el modo local.
    _movements.add(
      movement.withAudit(createdAt: now, updatedAt: now, createdBy: ownerId),
    );
    return _publish();
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((item) => item.id == movement.id);
    if (index != -1) {
      final previous = _movements[index];
      // Reto 3 (S5): createdAt/createdBy no cambian; updatedAt sí.
      _movements[index] = Movement(
        id: previous.id,
        title: movement.title,
        category: movement.category,
        amount: movement.amount,
        type: movement.type,
        date: movement.date,
        deletedAt: previous.deletedAt,
        createdAt: previous.createdAt,
        createdBy: previous.createdBy,
        updatedAt: _clock(),
      );
    }
    return _publish();
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    await _simulateNetwork();
    _movements.removeWhere((movement) => movement.id == movementId);
    return _publish();
  }

  @override
  Future<WalletSummary> clearMovements() async {
    await _simulateNetwork();
    _movements.clear();
    return _publish();
  }

  Future<void> _simulateNetwork() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }

  /// Vista inmutable: la interfaz no puede alterar el estado interno.
  /// Reto 2 (S5): solo los movimientos activos.
  WalletSummary _snapshot() => WalletSummary(
    movements: List<Movement>.unmodifiable(
      _movements.where((m) => !m.isDeleted),
    ),
  );

  static final List<Movement> _demoMovements = List<Movement>.unmodifiable([
    Movement(
      id: 'tx-001',
      title: 'Sueldo de prácticas',
      category: 'Trabajo',
      amount: 1200,
      type: MovementType.income,
      date: DateTime(2026, 11, 2),
    ),
    Movement(
      id: 'tx-002',
      title: 'Beca de comedor',
      category: 'Beca',
      amount: 450,
      type: MovementType.income,
      date: DateTime(2026, 11, 3),
    ),
    Movement(
      id: 'tx-003',
      title: 'Venta de apuntes',
      category: 'Ingreso extra',
      amount: 120,
      type: MovementType.income,
      date: DateTime(2026, 11, 5),
    ),
    Movement(
      id: 'tx-004',
      title: 'Pensión universitaria',
      category: 'Educación',
      amount: 350,
      type: MovementType.expense,
      date: DateTime(2026, 11, 4),
    ),
    Movement(
      id: 'tx-005',
      title: 'Pasajes al campus',
      category: 'Transporte',
      amount: 48,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-006',
      title: 'Almuerzo en el comedor',
      category: 'Alimentación',
      amount: 7.50,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-007',
      title: 'Plan de internet',
      category: 'Servicios',
      amount: 89.90,
      type: MovementType.expense,
      date: DateTime(2026, 11, 7),
    ),
  ]);
}
