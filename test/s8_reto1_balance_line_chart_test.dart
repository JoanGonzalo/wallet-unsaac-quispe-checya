import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

void main() {
  group('Reto 1 (S8) · Serie de saldo acumulado por día', () {
    test('calcula la serie cronológica agrupando varios movimientos del mismo día', () {
      final summary = WalletSummary(
        movements: [
          Movement(
            id: '3',
            title: 'Pasaje',
            category: 'Transporte',
            amount: 20,
            type: MovementType.expense,
            date: DateTime(2026, 11, 5, 18, 0),
          ),
          Movement(
            id: '1',
            title: 'Sueldo',
            category: 'Trabajo',
            amount: 500,
            type: MovementType.income,
            date: DateTime(2026, 11, 2, 9, 0),
          ),
          Movement(
            id: '2',
            title: 'Almuerzo',
            category: 'Alimentación',
            amount: 50,
            type: MovementType.expense,
            date: DateTime(2026, 11, 2, 13, 0),
          ),
          Movement(
            id: '4',
            title: 'Libros',
            category: 'Educación',
            amount: 600,
            type: MovementType.expense,
            date: DateTime(2026, 11, 10, 11, 0),
          ),
        ],
      );

      final data = DashboardCalculator.build(summary);
      expect(data.dailyBalance, hasLength(3));
      expect(data.dailyBalance[0].label, '02/11');
      expect(data.dailyBalance[0].delta, 450);
      expect(data.dailyBalance[0].cumulativeBalance, 450);
      expect(data.dailyBalance[1].label, '05/11');
      expect(data.dailyBalance[1].cumulativeBalance, 430);
      expect(data.dailyBalance[2].label, '10/11');
      expect(data.dailyBalance[2].cumulativeBalance, -170);
      expect(data.dailyBalance.last.cumulativeBalance, data.balance);
    });

    test('resumen vacío devuelve serie diaria vacía', () {
      final data = DashboardCalculator.build(
        const WalletSummary(movements: []),
      );
      expect(data.dailyBalance, isEmpty);
    });

    testWidgets('DashboardPage renderiza la gráfica de líneas con datos', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repo = InMemoryWalletRepository(latency: Duration.zero);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) =>
                MovementsBloc(repository: repo)..add(const MovementsStarted()),
            child: const DashboardPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Evolución del saldo acumulado'), findsOneWidget);
      expect(find.byType(LineChart), findsOneWidget);
    });
  });
}
