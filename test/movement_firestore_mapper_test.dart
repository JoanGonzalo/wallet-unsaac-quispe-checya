import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  final movement = Movement(
    id: 'tx-100',
    title: 'Beca',
    category: 'Beca',
    amount: 450,
    type: MovementType.income,
    date: DateTime(2026, 11, 3, 9, 30),
  );

  group('MovementFirestoreMapper (Sesión 5)', () {
    test('toMap escribe los campos del modelo y la fecha como Timestamp', () {
      final map = MovementFirestoreMapper.toMap(movement);

      expect(
        map.keys,
        // Reto 2 (S5): deletedAt se escribe nulo mientras está activo.
        unorderedEquals([
          'title',
          'category',
          'amount',
          'type',
          'date',
          'deletedAt',
        ]),
      );
      expect(map.containsKey('id'), isFalse);
      expect(map['date'], isA<Timestamp>());
      expect((map['date']! as Timestamp).toDate(), movement.date);
      expect(map['amount'], isA<num>());
      expect(map['type'], 'income');
    });

    test('fromMap reconstruye el id desde el documento', () {
      final map = MovementFirestoreMapper.toMap(movement);
      final restored = MovementFirestoreMapper.fromMap('tx-100', map);

      expect(restored, movement);
      expect(restored.id, 'tx-100');
    });

    test('los campos faltantes o con otro tipo usan valores seguros', () {
      final restored = MovementFirestoreMapper.fromMap('tx-x', {
        'amount': 'cien',
        'type': 'otro',
      });

      expect(restored.id, 'tx-x');
      expect(restored.title, 'Sin título');
      expect(restored.category, 'General');
      expect(restored.amount, 0);
      expect(restored.type, MovementType.expense);
      expect(restored.date, DateTime.fromMillisecondsSinceEpoch(0));
    });

    test('un amount entero se lee como double', () {
      final restored = MovementFirestoreMapper.fromMap('tx-int', {
        'title': 'Pasaje',
        'category': 'Transporte',
        'amount': 3,
        'type': 'expense',
        'date': Timestamp.fromDate(DateTime(2026, 11, 6)),
      });
      expect(restored.amount, 3.0);
      expect(restored.date, DateTime(2026, 11, 6));
    });
  });
}
