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
    this.deletedAt,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final MovementType type;
  final DateTime date;

  /// Reto 2 (S5): fecha del borrado lógico, o `null` si está activo. El
  /// movimiento enviado a la papelera conserva su `id` y sus datos.
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  /// Reto 3 (S5): auditoría. Las fija el servidor (`createdAt`, `updatedAt`)
  /// y la regla (`createdBy` = uid autenticado). Son metadatos: no forman
  /// parte de [props], así la igualdad compara el contenido del movimiento.
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;

  bool get isIncome => type == MovementType.income;

  double get signedAmount => isIncome ? amount : -amount;

  /// Reto 1 (S2): copia con cambios. No permite cambiar [id]: si el
  /// identificador cambiara, el movimiento se convertiría en otro y la
  /// eliminación o edición posterior fallaría.
  Movement copyWith({
    String? title,
    String? category,
    double? amount,
    MovementType? type,
    DateTime? date,
  }) {
    return Movement(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      date: date ?? this.date,
      deletedAt: deletedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
      createdBy: createdBy,
    );
  }

  /// Reto 3 (S5): copia con los campos de auditoría.
  Movement withAudit({
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
  }) => Movement(
    id: id,
    title: title,
    category: category,
    amount: amount,
    type: type,
    date: date,
    deletedAt: deletedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    createdBy: createdBy ?? this.createdBy,
  );

  /// Reto 2 (S5): copia marcada como borrada en [at].
  Movement markDeleted(DateTime at) => _withDeletedAt(at);

  /// Copia activa (sin `deletedAt`), para restaurar desde la papelera.
  Movement restored() => _withDeletedAt(null);

  Movement _withDeletedAt(DateTime? at) => Movement(
    id: id,
    title: title,
    category: category,
    amount: amount,
    type: type,
    date: date,
    deletedAt: at,
    createdAt: createdAt,
    updatedAt: updatedAt,
    createdBy: createdBy,
  );

  @override
  List<Object?> get props => [
    id,
    title,
    category,
    amount,
    type,
    date,
    deletedAt,
  ];
}
