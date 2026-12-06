import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Bloc que gobierna el resumen de movimientos de Wallet UNSAAC.
///
/// Recibe intenciones ([MovementsEvent]), consulta el repositorio y emite
/// estados ([MovementsState]). No conoce widgets, `BuildContext` ni Firebase:
/// esa separación permite probarlo con `blocTest` en milisegundos.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required this._repository}) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementUpdated>(_onUpdated);
    on<MovementRemoved>(_onRemoved);
    on<MovementsCleared>(_onCleared);
    on<MovementsFilterChanged>(_onFilterChanged);
  }

  final WalletRepository _repository;

  /// Mensajes estables que la interfaz puede mostrar tal cual. Al vivir en el
  /// bloc, las pruebas verifican el texto sin duplicarlo.
  static const String loadFailureMessage =
      'No se pudieron cargar los movimientos.';
  static const String addFailureMessage = 'No se pudo registrar el movimiento.';
  static const String updateFailureMessage =
      'No se pudo actualizar el movimiento.';
  static const String removeFailureMessage =
      'No se pudo eliminar el movimiento.';
  static const String clearFailureMessage = 'No se pudo vaciar el historial.';

  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;
    emit(const MovementsLoading());
    await _execute(emit, loadFailureMessage, _repository.loadSummary);
  }

  Future<void> _onAdded(MovementAdded event, Emitter<MovementsState> emit) {
    _markSaving(emit);
    return _execute(
      emit,
      addFailureMessage,
      () => _repository.addMovement(event.movement),
    );
  }

  Future<void> _onUpdated(MovementUpdated event, Emitter<MovementsState> emit) {
    _markSaving(emit);
    return _execute(
      emit,
      updateFailureMessage,
      () => _repository.updateMovement(event.movement),
    );
  }

  Future<void> _onRemoved(MovementRemoved event, Emitter<MovementsState> emit) {
    return _execute(
      emit,
      removeFailureMessage,
      () => _repository.removeMovement(event.movementId),
    );
  }

  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(emit, clearFailureMessage, _repository.clearMovements);
  }

  /// Reto 4 (S2): cambiar el filtro no consulta el repositorio. Si todavía no
  /// hay datos (carga o error), el evento se ignora.
  void _onFilterChanged(
    MovementsFilterChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(filter: event.filter));
    }
  }

  /// Último estado listo conocido, sin el indicador de guardado. Es `null`
  /// antes de la primera carga y durante una carga completa.
  MovementsReady? get _lastReady => switch (state) {
    MovementsReady ready => ready.copyWith(isSaving: false),
    MovementsFailure(:final previous) => previous,
    _ => null,
  };

  /// Reto 2 (S2): si la lista ya está visible, se emite una copia con
  /// `isSaving: true` antes de llamar al repositorio. La lista no desaparece;
  /// solo aparece un indicador. Al terminar, `_execute` emite un
  /// `MovementsReady` nuevo con `isSaving: false`.
  ///
  /// Si la escritura falla se emite `MovementsFailure`: un error de guardado
  /// debe ser explícito y no quedar oculto en una copia del estado listo.
  void _markSaving(Emitter<MovementsState> emit) {
    final current = state;
    if (!emit.isDone && current is MovementsReady) {
      emit(current.copyWith(isSaving: true));
    }
  }

  /// Patrón común de las cuatro operaciones: ejecutar, emitir el resumen o
  /// emitir un estado de error. La interfaz nunca ve la excepción original:
  /// ve un mensaje que puede mostrar.
  ///
  /// `emit.isDone` se comprueba después de cada `await` porque el bloc pudo
  /// cerrarse mientras la operación estaba en curso; emitir en ese momento
  /// lanzaría un `StateError`.
  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation,
  ) async {
    if (emit.isDone) return;
    final previous = _lastReady;
    try {
      final summary = await operation();
      if (emit.isDone) return;
      // Reto 4 (S2): el filtro elegido se conserva tras cada operación.
      emit(
        MovementsReady(summary, filter: previous?.filter ?? MovementFilter.all),
      );
    } on Exception {
      if (emit.isDone) return;
      emit(MovementsFailure(failureMessage, previous: previous));
    }
  }
}
