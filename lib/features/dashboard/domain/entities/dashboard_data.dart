import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Total agregado por categoría para el gráfico circular.
class CategoryTotal extends Equatable {
  const CategoryTotal({
    required this.category,
    required this.total,
    required this.count,
  });

  final String category;
  final double total;
  final int count;

  @override
  List<Object?> get props => [category, total, count];
}

/// Ingresos y egresos de un mes para el gráfico de barras.
class MonthlyTotal extends Equatable {
  const MonthlyTotal({
    required this.year,
    required this.month,
    required this.income,
    required this.expenses,
  });

  final int year;
  final int month;
  final double income;
  final double expenses;

  String get label {
    const names = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'set',
      'oct',
      'nov',
      'dic',
    ];
    return '${names[month - 1]} ${year.toString().substring(2)}';
  }

  @override
  List<Object?> get props => [year, month, income, expenses];
}

/// Punto diario del saldo acumulado para la gráfica de líneas (Reto 1, S8).
class DailyBalancePoint extends Equatable {
  const DailyBalancePoint({
    required this.date,
    required this.delta,
    required this.cumulativeBalance,
  });

  final DateTime date;
  final double delta;
  final double cumulativeBalance;

  String get label =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

  @override
  List<Object?> get props => [date, delta, cumulativeBalance];
}

/// Variación de egresos entre los dos últimos meses (Reto 2, S8).
class MonthExpenseComparison extends Equatable {
  const MonthExpenseComparison({
    required this.current,
    required this.previous,
    required this.delta,
    required this.percentChange,
  });

  final MonthlyTotal current;
  final MonthlyTotal previous;
  final double delta;

  /// `null` cuando `previous.expenses == 0` para evitar división por cero.
  final double? percentChange;

  bool get hasBaseline => percentChange != null;
  bool get isIncrease => delta > 0;
  bool get isDecrease => delta < 0;

  @override
  List<Object?> get props => [current, previous, delta, percentChange];
}

/// Resultado del panel: indicadores y series agregadas.
class DashboardData extends Equatable {
  const DashboardData({
    required this.income,
    required this.expenses,
    required this.balance,
    required this.byCategory,
    required this.byMonth,
    required this.movementCount,
    this.dailyBalance = const [],
    this.expenseComparison,
  });

  final double income;
  final double expenses;
  final double balance;
  final List<CategoryTotal> byCategory;
  final List<MonthlyTotal> byMonth;
  final int movementCount;
  final List<DailyBalancePoint> dailyBalance;
  final MonthExpenseComparison? expenseComparison;

  bool get isEmpty => movementCount == 0;

  @override
  List<Object?> get props => [
    income,
    expenses,
    balance,
    byCategory,
    byMonth,
    movementCount,
    dailyBalance,
    expenseComparison,
  ];
}

/// Filtros del panel: tipo de movimiento y rango de fechas.
class DashboardFilter extends Equatable {
  const DashboardFilter({this.type, this.from, this.to});

  final MovementType? type;
  final DateTime? from;
  final DateTime? to;

  DashboardFilter copyWith({
    MovementType? type,
    DateTime? from,
    DateTime? to,
    bool clearType = false,
    bool clearRange = false,
  }) {
    return DashboardFilter(
      type: clearType ? null : (type ?? this.type),
      from: clearRange ? null : (from ?? this.from),
      to: clearRange ? null : (to ?? this.to),
    );
  }

  @override
  List<Object?> get props => [type, from, to];
}

/// Calcula el panel en el dominio, sin widgets ni Firestore.
abstract final class DashboardCalculator {
  static DashboardData build(
    WalletSummary summary, {
    MovementType? type,
    DateTime? from,
    DateTime? to,
  }) {
    final filtered = summary.movements.where((movement) {
      if (type != null && movement.type != type) return false;
      if (from != null && movement.date.isBefore(from)) return false;
      if (to != null && movement.date.isAfter(to)) return false;
      return true;
    }).toList();

    var income = 0.0;
    var expenses = 0.0;
    final categoryMap = <String, double>{};
    final categoryCount = <String, int>{};
    final monthIncome = <String, double>{};
    final monthExpenses = <String, double>{};
    final monthKeys = <String, (int, int)>{};
    final dayDelta = <int, double>{};
    final dayDates = <int, DateTime>{};

    for (final movement in filtered) {
      if (movement.isIncome) {
        income += movement.amount;
      } else {
        expenses += movement.amount;
      }
      final dayKey =
          movement.date.year * 10000 +
          movement.date.month * 100 +
          movement.date.day;
      dayDates.putIfAbsent(
        dayKey,
        () => DateTime(movement.date.year, movement.date.month, movement.date.day),
      );
      final signed = movement.isIncome ? movement.amount : -movement.amount;
      dayDelta.update(dayKey, (v) => v + signed, ifAbsent: () => signed);
      categoryMap.update(
        movement.category,
        (value) => value + movement.amount,
        ifAbsent: () => movement.amount,
      );
      categoryCount.update(
        movement.category,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
      final key = '${movement.date.year}-${movement.date.month}';
      monthKeys[key] = (movement.date.year, movement.date.month);
      if (movement.isIncome) {
        monthIncome.update(
          key,
          (value) => value + movement.amount,
          ifAbsent: () => movement.amount,
        );
      } else {
        monthExpenses.update(
          key,
          (value) => value + movement.amount,
          ifAbsent: () => movement.amount,
        );
      }
    }

    final byCategory =
        categoryMap.entries
            .map(
              (entry) => CategoryTotal(
                category: entry.key,
                total: entry.value,
                count: categoryCount[entry.key] ?? 0,
              ),
            )
            .toList()
          ..sort((a, b) => b.total.compareTo(a.total));

    final byMonth =
        monthKeys.entries
            .map(
              (entry) => MonthlyTotal(
                year: entry.value.$1,
                month: entry.value.$2,
                income: monthIncome[entry.key] ?? 0,
                expenses: monthExpenses[entry.key] ?? 0,
              ),
            )
            .toList()
          ..sort((a, b) {
            final yearCompare = a.year.compareTo(b.year);
            return yearCompare != 0
                ? yearCompare
                : a.month.compareTo(b.month);
          });

    final sortedDayKeys = dayDates.keys.toList()..sort();
    var running = 0.0;
    final dailyBalance = <DailyBalancePoint>[];
    for (final key in sortedDayKeys) {
      final delta = dayDelta[key] ?? 0;
      running += delta;
      dailyBalance.add(
        DailyBalancePoint(
          date: dayDates[key]!,
          delta: delta,
          cumulativeBalance: running,
        ),
      );
    }

    return DashboardData(
      income: income,
      expenses: expenses,
      balance: income - expenses,
      byCategory: byCategory,
      byMonth: byMonth,
      movementCount: filtered.length,
      dailyBalance: dailyBalance,
      expenseComparison: compareLastMonths(byMonth),
    );
  }

  /// Reto 2 (S8): calcula la variación porcentual de egresos frente al mes
  /// anterior manejando explícitamente el caso de división por cero.
  static MonthExpenseComparison? compareLastMonths(List<MonthlyTotal> byMonth) {
    if (byMonth.length < 2) return null;
    final previous = byMonth[byMonth.length - 2];
    final current = byMonth.last;
    final delta = current.expenses - previous.expenses;
    final double? percentChange = previous.expenses <= 0
        ? null
        : (delta / previous.expenses) * 100.0;
    return MonthExpenseComparison(
      current: current,
      previous: previous,
      delta: delta,
      percentChange: percentChange,
    );
  }
}
