import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

Movement _m(String id, DateTime date) => Movement(
  id: id,
  title: 'Movimiento $id',
  category: 'General',
  amount: 10,
  type: MovementType.expense,
  date: date,
);

void main() {
  group('Reto 1 (S5) · consulta por rango de fechas', () {
    test('MonthRange es semiabierto [día 1, día 1 del mes siguiente)', () {
      final range = MonthRange(DateTime(2026, 11, 17));
      expect(range.start, DateTime(2026, 11));
      expect(range.end, DateTime(2026, 12));
      expect(range.contains(DateTime(2026, 11, 30, 23, 59, 59)), isTrue);
      expect(range.contains(DateTime(2026, 12)), isFalse);
      expect(range.contains(DateTime(2026, 10, 31, 23, 59)), isFalse);
    });

    test('diciembre pasa al año siguiente', () {
      final range = MonthRange(DateTime(2026, 12, 5));
      expect(range.end, DateTime(2027));
    });

    test(
      'watchMonth no trae documentos de otro mes y ordena descendente',
      () async {
        final repository = InMemoryWalletRepository(
          latency: Duration.zero,
          movements: [
            _m('oct-31', DateTime(2026, 10, 31, 23, 59)),
            _m('nov-02', DateTime(2026, 11, 2)),
            _m('nov-30', DateTime(2026, 11, 30, 22)),
            _m('nov-15', DateTime(2026, 11, 15)),
            _m('dic-01', DateTime(2026, 12)),
          ],
        );

        final november = await repository.watchMonth(DateTime(2026, 11)).first;

        expect(november.movements.map((m) => m.id), [
          'nov-30',
          'nov-15',
          'nov-02',
        ]);
      },
    );

    test('watchMonth emite de nuevo cuando cambia el mes consultado', () async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);
      final emitted = <int>[];
      final sub = repository
          .watchMonth(DateTime(2026, 11))
          .listen((s) => emitted.add(s.movements.length));
      await Future<void>.delayed(Duration.zero);

      await repository.addMovement(_m('nov-20', DateTime(2026, 11, 20)));
      await repository.addMovement(_m('dic-02', DateTime(2026, 12, 2)));
      await Future<void>.delayed(Duration.zero);

      expect(emitted, [7, 8, 8]);
      await sub.cancel();
    });
  });
}
