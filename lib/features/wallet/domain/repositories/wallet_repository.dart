import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Contrato de la capa de datos.
///
/// La presentación y el dominio dependen de esta abstracción, nunca de una
/// implementación concreta. Cada operación de escritura devuelve el
/// [WalletSummary] actualizado: el bloc emite ese valor sin una segunda
/// lectura y sin calcular nada por su cuenta.
abstract interface class WalletRepository {
  /// Lectura puntual del resumen.
  Future<WalletSummary> loadSummary();

  /// Sesión 5: emite el resumen actual y luego cada cambio (alta, edición,
  /// baja o un cambio hecho desde otro dispositivo). La interfaz no sabe si
  /// detrás hay Firestore o memoria.
  Stream<WalletSummary> watchSummary();

  /// Reto 1 (S5): movimientos del mes de [month] (del día 1 a las 00:00 al
  /// día 1 del mes siguiente, sin incluirlo), del más reciente al más
  /// antiguo.
  Stream<WalletSummary> watchMonth(DateTime month);

  /// Agrega [movement] y devuelve el resumen resultante.
  Future<WalletSummary> addMovement(Movement movement);

  /// Reto 1 (S2): reemplaza el movimiento con el mismo `id` conservando su
  /// posición. Si el identificador no existe, devuelve el mismo resumen.
  Future<WalletSummary> updateMovement(Movement movement);

  /// Elimina el movimiento con [movementId]. Es idempotente: si el
  /// identificador no existe, devuelve el mismo resumen sin fallar.
  Future<WalletSummary> removeMovement(String movementId);

  /// Reto 2 (S5): borrado lógico. Marca `deletedAt` y el movimiento deja de
  /// aparecer en [watchSummary] y [loadSummary], pero el documento no se
  /// borra: la papelera ([watchTrash]) se puede reconstruir y el id se
  /// conserva.
  Future<WalletSummary> softDelete(String movementId);

  /// Reto 2 (S5): movimientos con `deletedAt`, del borrado más reciente al
  /// más antiguo.
  Stream<List<Movement>> watchTrash();

  /// Reto 3 (S6): saca un movimiento de la papelera (`deletedAt` vuelve a
  /// `null`). El id y la auditoría de creación se conservan. Si el id no
  /// existe o no está en la papelera, devuelve el mismo resumen.
  Future<WalletSummary> restore(String movementId);

  /// Vacía el historial.
  Future<WalletSummary> clearMovements();
}
