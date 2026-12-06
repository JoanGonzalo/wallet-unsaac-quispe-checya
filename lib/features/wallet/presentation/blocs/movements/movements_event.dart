import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Intenciones que la interfaz puede enviar al [MovementsBloc].
///
/// La clase base es `sealed`: todos los subtipos viven en este archivo y el
/// compilador los conoce. Los nombres están en pasado y describen la
/// intención del usuario, no el widget que la origina.
sealed class MovementsEvent extends Equatable {
  const MovementsEvent();

  @override
  List<Object?> get props => const [];
}

/// La pantalla se abrió o el usuario pidió reintentar la carga.
final class MovementsStarted extends MovementsEvent {
  const MovementsStarted();
}

/// El usuario registró un movimiento nuevo.
final class MovementAdded extends MovementsEvent {
  const MovementAdded(this.movement);

  final Movement movement;

  @override
  List<Object?> get props => [movement];
}

/// Reto 1 (S2): el usuario corrigió un movimiento existente.
final class MovementUpdated extends MovementsEvent {
  const MovementUpdated(this.movement);

  final Movement movement;

  @override
  List<Object?> get props => [movement];
}

/// El usuario eliminó un movimiento.
final class MovementRemoved extends MovementsEvent {
  const MovementRemoved(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

/// Reto 3 (S6): el usuario movió un movimiento a la papelera (borrado
/// lógico con `deletedAt`).
final class MovementTrashed extends MovementsEvent {
  const MovementTrashed(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

/// Reto 3 (S6): el usuario restauró un movimiento de la papelera.
final class MovementRestored extends MovementsEvent {
  const MovementRestored(this.movementId);

  final String movementId;

  @override
  List<Object?> get props => [movementId];
}

/// Reto 2 (S6): el usuario escribió en el buscador.
final class MovementsSearchChanged extends MovementsEvent {
  const MovementsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// Reto 4 (S2): el usuario eligió qué tipo de movimientos ver.
final class MovementsFilterChanged extends MovementsEvent {
  const MovementsFilterChanged(this.filter);

  final MovementFilter filter;

  @override
  List<Object?> get props => [filter];
}

/// El usuario vació el historial.
final class MovementsCleared extends MovementsEvent {
  const MovementsCleared();
}
