import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

WalletSummary _syntheticSummary(int count) {
  const categories = [
    'Alimentación',
    'Transporte',
    'Educación',
    'Trabajo',
    'Beca',
    'Vivienda',
    'Salud',
  ];
  final base = DateTime(2026, 1, 1);
  return WalletSummary(
    movements: List<Movement>.generate(count, (i) {
      return Movement(
        id: 'bench-$i',
        title: 'Mov $i',
        category: categories[i % categories.length],
        amount: ((i % 50) + 1) * 5.0,
        type: i % 3 == 0 ? MovementType.income : MovementType.expense,
        date: base.add(Duration(days: i % 365)),
      );
    }),
  );
}

void main() {
  group('Reto 2 (S9) · Benchmark de DashboardCalculator', () {
    test('procesa 1 000 movimientos dentro del presupuesto de un frame', () {
      final summary = _syntheticSummary(1000);
      DashboardCalculator.build(summary); // warmup

      final sw = Stopwatch()..start();
      final data = DashboardCalculator.build(summary);
      sw.stop();

      expect(data.movementCount, 1000);
      expect(data.byCategory, hasLength(7));
      expect(data.byMonth, hasLength(12));
      expect(sw.elapsedMilliseconds, lessThan(100));
    });

    test('procesa 10 000 movimientos y coincide con ejecución en Isolate', () async {
      final summary = _syntheticSummary(10000);
      DashboardCalculator.build(summary); // warmup

      final sw = Stopwatch()..start();
      final syncData = DashboardCalculator.build(summary);
      sw.stop();

      final isoData = await Isolate.run(
        () => DashboardCalculator.build(summary),
      );

      expect(syncData.movementCount, 10000);
      expect(isoData, syncData);
      expect(sw.elapsedMilliseconds, lessThan(500));
    });
  });
}
