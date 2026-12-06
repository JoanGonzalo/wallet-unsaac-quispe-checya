import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  final now = DateTime(2026, 12, 6, 10, 30);

  group('Reto 2 (S5) · borrado lógico', () {
    test('el movimiento desaparece de la lista pero no se borra', () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        clock: () => now,
      );

      final summary = await repository.softDelete('tx-001');

      expect(summary.movements.any((m) => m.id == 'tx-001'), isFalse);
      expect(summary.movements, hasLength(6));
      expect((await repository.loadSummary()).movements, hasLength(6));

      final trash = await repository.watchTrash().first;
      expect(trash, hasLength(1));
      expect(trash.single.id, 'tx-001'); // el id se conserva
      expect(trash.single.title, 'Sueldo de prácticas');
      expect(trash.single.deletedAt, now);
    });

    test(
      'borrar dos veces es idempotente y conserva la primera fecha',
      () async {
        var clock = now;
        final repository = InMemoryWalletRepository(
          latency: Duration.zero,
          clock: () => clock,
        );
        await repository.softDelete('tx-002');
        clock = now.add(const Duration(hours: 1));
        await repository.softDelete('tx-002');

        final trash = await repository.watchTrash().first;
        expect(trash.single.deletedAt, now);
      },
    );

    test('watchSummary emite la lista sin el movimiento borrado', () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);
      final lengths = <int>[];
      final sub = repository.watchSummary().listen(
        (s) => lengths.add(s.movements.length),
      );
      await Future<void>.delayed(Duration.zero);
      await repository.softDelete('tx-003');
      await Future<void>.delayed(Duration.zero);
      expect(lengths, [7, 6]);
      await sub.cancel();
    });

    test('el mapper escribe deletedAt nulo y lee el Timestamp', () {
      final active = Movement(
        id: 'tx-1',
        title: 'Pasaje',
        category: 'Transporte',
        amount: 3,
        type: MovementType.expense,
        date: DateTime(2026, 11, 6),
      );
      final map = MovementFirestoreMapper.toMap(active);
      expect(map.containsKey('deletedAt'), isTrue);
      expect(map['deletedAt'], isNull);

      final deleted = MovementFirestoreMapper.fromMap('tx-1', {
        ...map,
        'deletedAt': Timestamp.fromDate(now),
      });
      expect(deleted.isDeleted, isTrue);
      expect(deleted.deletedAt, now);
      expect(deleted.restored(), active);
    });
  });
}
