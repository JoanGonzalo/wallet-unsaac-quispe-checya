import 'package:equatable/equatable.dart';

/// Tipo de movimiento financiero.
enum MovementType { income, expense }

/// Movimiento individual de la billetera.
///
/// `amount` siempre es positivo; el signo se deriva del [type]. Esta decisión
/// evita inconsistencias al sumar y simplifica el cálculo del saldo.
///
/// Sesión 2: compara por valor con [Equatable]. Todos los campos forman parte
/// de [props], incluida la fecha: si se omitiera, dos movimientos del mismo
/// monto en días distintos se considerarían iguales y el bloc dejaría de
/// emitir cambios reales.
class Movement extends Equatable {
  const Movement({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.type,
    required this.date,
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final MovementType type;
  final DateTime date;

  bool get isIncome => type == MovementType.income;

  double get signedAmount => isIncome ? amount : -amount;

  @override
  List<Object?> get props => [id, title, category, amount, type, date];
}
