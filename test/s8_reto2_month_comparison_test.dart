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
  group('Reto 2 (S8) · Comparación con el mes anterior', () {
    test('calcula aumento y disminución porcentual de egresos', () {
      const up = [
        MonthlyTotal(year: 2026, month: 10, income: 1000, expenses: 200),
        MonthlyTotal(year: 2026, month: 11, income: 1000, expenses: 250),
      ];
      final compUp = DashboardCalculator.compareLastMonths(up)!;
      expect(compUp.delta, 50);
      expect(compUp.percentChange, closeTo(25.0, 0.001));
      expect(compUp.isIncrease, isTrue);

      const down = [
        MonthlyTotal(year: 2026, month: 10, income: 1000, expenses: 400),
        MonthlyTotal(year: 2026, month: 11, income: 1000, expenses: 300),
      ];
      final compDown = DashboardCalculator.compareLastMonths(down)!;
      expect(compDown.delta, -100);
      expect(compDown.percentChange, closeTo(-25.0, 0.001));
      expect(compDown.isDecrease, isTrue);
    });

    test('maneja división por cero cuando el mes anterior no tuvo egresos', () {
      const zeroPrev = [
        MonthlyTotal(year: 2026, month: 10, income: 500, expenses: 0),
        MonthlyTotal(year: 2026, month: 11, income: 500, expenses: 120),
      ];
      final comp = DashboardCalculator.compareLastMonths(zeroPrev)!;
      expect(comp.hasBaseline, isFalse);
      expect(comp.percentChange, isNull);
      expect(comp.delta, 120);
    });

    test('con menos de dos meses devuelve null', () {
      final oneMonth = DashboardCalculator.build(
        WalletSummary(
          movements: [
            Movement(
              id: '1',
              title: 'Gasto',
              category: 'Varios',
              amount: 50,
              type: MovementType.expense,
              date: DateTime(2026, 11, 5),
            ),
          ],
        ),
      );
      expect(oneMonth.expenseComparison, isNull);
    });

    testWidgets('muestra la flecha y el porcentaje en DashboardPage', (
      tester,
    ) async {
      final repo = InMemoryWalletRepository(latency: Duration.zero);
      await repo.clearMovements();
      await repo.addMovement(
        Movement(
          id: 'm1',
          title: 'Alquiler oct',
          category: 'Vivienda',
          amount: 200,
          type: MovementType.expense,
          date: DateTime(2026, 10, 10),
        ),
      );
      await repo.addMovement(
        Movement(
          id: 'm2',
          title: 'Alquiler nov',
          category: 'Vivienda',
          amount: 300,
          type: MovementType.expense,
          date: DateTime(2026, 11, 10),
        ),
      );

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

      expect(find.byKey(const Key('dashboard_month_comparison')), findsOneWidget);
      expect(find.byIcon(Icons.trending_up_rounded), findsOneWidget);
      expect(find.textContaining('+50.0%'), findsOneWidget);
    });
  });
}
