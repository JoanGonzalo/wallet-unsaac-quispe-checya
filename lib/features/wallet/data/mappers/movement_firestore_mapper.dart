import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Conversión `Movement` ↔ documento de `users/{uid}/transactions/{txId}`
/// (Sesión 5).
///
/// Toda la dependencia de `cloud_firestore` vive aquí: la entidad del dominio
/// no la importa. El `id` no se guarda como campo: es el identificador del
/// documento y llega desde `DocumentSnapshot.id`.
abstract final class MovementFirestoreMapper {
  static const String title = 'title';
  static const String category = 'category';
  static const String amount = 'amount';
  static const String type = 'type';
  static const String date = 'date';

  /// Reto 2 (S5): `null` si está activo; Timestamp del borrado lógico.
  static const String deletedAt = 'deletedAt';

  /// Escribe los cinco campos con su tipo: `amount` number, `type` string
  /// (`income` | `expense`) y `date` Timestamp (permite ordenar y filtrar
  /// por rango; un string dependería del formato).
  static Map<String, Object?> toMap(Movement movement) => {
    title: movement.title,
    category: movement.category,
    amount: movement.amount,
    type: movement.type.name,
    date: Timestamp.fromDate(movement.date),
    // Se escribe `null` explícito: la consulta `where('deletedAt',
    // isNull: true)` solo encuentra documentos que tienen el campo.
    deletedAt: movement.deletedAt == null
        ? null
        : Timestamp.fromDate(movement.deletedAt!),
  };

  /// Reconstruye el movimiento. Tolera campos faltantes o con otro tipo y
  /// usa valores seguros: título «Sin título», monto 0, tipo egreso y fecha
  /// de época, para que un documento incompleto no rompa la lista.
  static Movement fromMap(String id, Map<String, Object?> data) {
    return Movement(
      id: id,
      title: _string(data[title], fallback: 'Sin título'),
      category: _string(data[category], fallback: 'General'),
      amount: _double(data[amount]),
      type: data[type] == MovementType.income.name
          ? MovementType.income
          : MovementType.expense,
      date: _date(data[date]),
      deletedAt: data[deletedAt] == null ? null : _date(data[deletedAt]),
    );
  }

  static Movement fromSnapshot(DocumentSnapshot<Map<String, Object?>> doc) =>
      fromMap(doc.id, doc.data() ?? const {});

  static String _string(Object? value, {required String fallback}) {
    if (value is String && value.trim().isNotEmpty) return value;
    return fallback;
  }

  static double _double(Object? value) => value is num ? value.toDouble() : 0;

  static DateTime _date(Object? value) => switch (value) {
    Timestamp() => value.toDate(),
    DateTime() => value,
    _ => DateTime.fromMillisecondsSinceEpoch(0),
  };
}
