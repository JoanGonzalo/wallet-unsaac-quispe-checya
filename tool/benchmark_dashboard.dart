import 'dart:io';
import 'dart:isolate';

import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

WalletSummary _generate(int count) {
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
  final items = List<Movement>.generate(count, (i) {
    final isIncome = i % 4 == 0;
    return Movement(
      id: 'tx-$i',
      title: 'Movimiento $i',
      category: categories[i % categories.length],
      amount: ((i % 97) + 1) * 7.5,
      type: isIncome ? MovementType.income : MovementType.expense,
      date: base.add(Duration(days: i % 365)),
    );
  });
  return WalletSummary(movements: items);
}

Future<void> _measure(int count) async {
  final summary = _generate(count);
  // Warmup JIT
  DashboardCalculator.build(summary);

  const runs = 10;
  final syncTimes = <double>[];
  late DashboardData lastSync;
  for (var i = 0; i < runs; i++) {
    final sw = Stopwatch()..start();
    lastSync = DashboardCalculator.build(summary);
    sw.stop();
    syncTimes.add(sw.elapsedMicroseconds / 1000.0);
  }

  final isoTimes = <double>[];
  late DashboardData lastIso;
  for (var i = 0; i < 5; i++) {
    final sw = Stopwatch()..start();
    lastIso = await Isolate.run(() => DashboardCalculator.build(summary));
    sw.stop();
    isoTimes.add(sw.elapsedMicroseconds / 1000.0);
  }

  final syncAvg = syncTimes.reduce((a, b) => a + b) / syncTimes.length;
  final syncMax = syncTimes.reduce((a, b) => a > b ? a : b);
  final isoAvg = isoTimes.reduce((a, b) => a + b) / isoTimes.length;
  final isoMax = isoTimes.reduce((a, b) => a > b ? a : b);

  stdout.writeln(
    'N=${count.toString().padLeft(5)} | '
    'sync avg=${syncAvg.toStringAsFixed(2)} ms (max=${syncMax.toStringAsFixed(2)} ms) | '
    'Isolate.run avg=${isoAvg.toStringAsFixed(2)} ms (max=${isoMax.toStringAsFixed(2)} ms) | '
    'equal=${lastSync == lastIso}',
  );
}

Future<void> main() async {
  stdout.writeln('=== Benchmark DashboardCalculator.build (Reto 2, S9) ===');
  await _measure(1000);
  await _measure(10000);
}
