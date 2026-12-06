import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Resumen financiero que consume la pantalla principal.
///
/// Los totales se calculan en el dominio, no en la interfaz: así la misma
/// lógica sirve para la pantalla, las pruebas y, más adelante, Firestore.
///
/// Sesión 2: igualdad por lista. Equatable compara la lista elemento por
/// elemento y cada elemento usa la igualdad de [Movement].
class WalletSummary extends Equatable {
  const WalletSummary({required this.movements});

  final List<Movement> movements;

  double get income => movements
      .where((movement) => movement.isIncome)
      .fold(0, (total, movement) => total + movement.amount);

  double get expenses => movements
      .where((movement) => !movement.isIncome)
      .fold(0, (total, movement) => total + movement.amount);

  double get balance => income - expenses;

  bool get isEmpty => movements.isEmpty;

  /// Reto 1 (S6): proyecciones puras para la actualización optimista. No
  /// tocan el repositorio; el bloc las muestra mientras espera la respuesta
  /// y, si la escritura falla, vuelve al último resumen confirmado.
  WalletSummary withAdded(Movement movement) =>
      WalletSummary(movements: List.unmodifiable([...movements, movement]));

  WalletSummary withReplaced(Movement movement) => WalletSummary(
    movements: List.unmodifiable([
      for (final item in movements) item.id == movement.id ? movement : item,
    ]),
  );

  WalletSummary without(String movementId) => WalletSummary(
    movements: List.unmodifiable([
      for (final item in movements)
        if (item.id != movementId) item,
    ]),
  );

  @override
  List<Object?> get props => [movements];
}
