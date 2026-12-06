import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  final movement = Movement(
    id: 'tx-200',
    title: 'Pasaje',
    category: 'Transporte',
    amount: 3,
    type: MovementType.expense,
    date: DateTime(2026, 11, 6),
  );

  group('Reto 3 (S5) · auditoría de escrituras', () {
    test('toCreateMap agrega createdBy y fechas del servidor', () {
      final map = MovementFirestoreMapper.toCreateMap(movement, 'uid-ana');

      expect(map['createdBy'], 'uid-ana');
      expect(map['createdAt'], FieldValue.serverTimestamp());
      expect(map['updatedAt'], FieldValue.serverTimestamp());
      expect(map['title'], 'Pasaje');
    });

    test('toUpdateMap no envía createdAt ni createdBy', () {
      final map = MovementFirestoreMapper.toUpdateMap(movement);

      expect(map.containsKey('createdAt'), isFalse);
      expect(map.containsKey('createdBy'), isFalse);
      expect(map.containsKey('deletedAt'), isFalse);
      expect(map['updatedAt'], FieldValue.serverTimestamp());
    });

    test('fromMap conserva las fechas y el autor', () {
      final created = DateTime(2026, 12, 1, 8);
      final updated = DateTime(2026, 12, 2, 9, 15);
      final restored = MovementFirestoreMapper.fromMap('tx-200', {
        ...MovementFirestoreMapper.toMap(movement),
        'createdAt': Timestamp.fromDate(created),
        'updatedAt': Timestamp.fromDate(updated),
        'createdBy': 'uid-ana',
      });

      expect(restored.createdAt, created);
      expect(restored.updatedAt, updated);
      expect(restored.createdBy, 'uid-ana');
      expect(restored, movement); // la auditoría no altera la igualdad
    });

    test('una escritura pendiente (serverTimestamp aún nulo) no rompe', () {
      final restored = MovementFirestoreMapper.fromMap('tx-200', {
        ...MovementFirestoreMapper.toMap(movement),
        'createdAt': null,
        'updatedAt': null,
        'createdBy': 'uid-ana',
      });
      expect(restored.createdAt, isNull);
      expect(restored.createdBy, 'uid-ana');
    });

    test(
      'en memoria, editar conserva createdAt/createdBy y cambia updatedAt',
      () async {
        var clock = DateTime(2026, 12, 6, 10);
        final repository = InMemoryWalletRepository(
          latency: Duration.zero,
          movements: const [],
          clock: () => clock,
          ownerId: 'uid-ana',
        );
        await repository.addMovement(movement);

        clock = DateTime(2026, 12, 6, 11);
        final summary = await repository.updateMovement(
          movement.copyWith(amount: 4.5),
        );

        final saved = summary.movements.single;
        expect(saved.amount, 4.5);
        expect(saved.createdBy, 'uid-ana');
        expect(saved.createdAt, DateTime(2026, 12, 6, 10));
        expect(saved.updatedAt, DateTime(2026, 12, 6, 11));
      },
    );
  });
}
