import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

void main() {
  group('Casos límite del panel (Sesión 9)', () {
    test('un filtro sin coincidencias devuelve un panel vacío', () {
      final summary = WalletSummary(
        movements: [
          Movement(
            id: 'inc-1',
            title: 'Beca',
            category: 'Beca',
            amount: 500,
            type: MovementType.income,
            date: DateTime(2026, 11, 2),
          ),
        ],
      );

      final data = DashboardCalculator.build(
        summary,
        type: MovementType.expense,
      );
      expect(data.isEmpty, isTrue);
      expect(data.balance, 0);
      expect(data.byMonth, isEmpty);
    });

    test('un exceso de egresos produce saldo negativo consistente', () {
      final summary = WalletSummary(
        movements: [
          Movement(
            id: 'inc-1',
            title: 'Trabajo',
            category: 'Trabajo',
            amount: 200,
            type: MovementType.income,
            date: DateTime(2026, 11, 2),
          ),
          Movement(
            id: 'exp-1',
            title: 'Matrícula',
            category: 'Educación',
            amount: 650,
            type: MovementType.expense,
            date: DateTime(2026, 11, 4),
          ),
        ],
      );

      final data = DashboardCalculator.build(summary);
      expect(data.income, 200);
      expect(data.expenses, 650);
      expect(data.balance, -450);
      expect(data.dailyBalance.last.cumulativeBalance, -450);
    });
  });
}
