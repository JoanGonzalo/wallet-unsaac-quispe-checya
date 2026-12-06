import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

void main() {
  test(
    'el repositorio en memoria entrega los movimientos de demostración',
    () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);

      final summary = await repository.loadSummary();

      expect(summary.movements, hasLength(7));
      expect(summary.income, 1770);
      expect(summary.expenses, 495.40);
      expect(summary.balance, closeTo(1274.60, 0.001));
    },
  );

  group('watchSummary (Sesión 5)', () {
    test('emite el estado inicial al suscribirse', () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);
      final first = await repository.watchSummary().first;
      expect(first.movements, hasLength(7));
    });

    test('emite el estado nuevo después de cada cambio', () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);
      final emitted = <WalletSummary>[];
      final sub = repository.watchSummary().listen(emitted.add);
      await Future<void>.delayed(Duration.zero);

      await repository.addMovement(
        Movement(
          id: 'tx-100',
          title: 'Venta',
          category: 'Ingreso extra',
          amount: 20,
          type: MovementType.income,
          date: DateTime(2026, 11, 8),
        ),
      );
      await repository.removeMovement('tx-001');
      await Future<void>.delayed(Duration.zero);

      expect(emitted.map((s) => s.movements.length), [7, 8, 7]);
      expect(emitted.last.movements.any((m) => m.id == 'tx-001'), isFalse);
      await sub.cancel();
    });

    test('varios oyentes reciben el mismo cambio (broadcast)', () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);
      final a = repository.watchSummary().skip(1).first;
      final b = repository.watchSummary().skip(1).first;
      await Future<void>.delayed(Duration.zero);
      await repository.clearMovements();
      expect((await a).isEmpty, isTrue);
      expect((await b).isEmpty, isTrue);
    });
  });
}
