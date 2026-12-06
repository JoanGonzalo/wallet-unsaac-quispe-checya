import 'package:bloc_concurrency/bloc_concurrency.dart';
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
///
/// Sesión 6: la lectura es reactiva. [MovementsStarted] se suscribe a
/// `watchSummary()` con `emit.forEach` y el stream pasa a ser la fuente de
/// verdad: un alta hecha en otro dispositivo también llega aquí. Las
/// escrituras llaman al repositorio y emiten el resumen que devuelve (el
/// stream emite el mismo valor y `Equatable` descarta el duplicado).
///
/// Reto 1 (S6): con [optimistic] en `true`, alta, edición y papelera se
/// muestran antes de que el repositorio responda y se revierten si falla.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required this._repository, this.optimistic = false})
    : super(const MovementsInitial()) {
    // `restartable`: un reintento o un cambio de usuario cancela la
    // suscripción anterior antes de abrir la nueva. Nunca hay dos streams
    // vivos ni se guarda un StreamSubscription a mano.
    on<MovementsStarted>(_onStarted, transformer: restartable());
    on<MovementAdded>(_onAdded);
    on<MovementUpdated>(_onUpdated);
    on<MovementRemoved>(_onRemoved);
    on<MovementTrashed>(_onTrashed);
    on<MovementRestored>(_onRestored);
    on<MovementsCleared>(_onCleared);
    on<MovementsFilterChanged>(_onFilterChanged);
    on<MovementsSearchChanged>(_onSearchChanged);
  }

  final WalletRepository _repository;

  /// Reto 1 (S6): actualización optimista con rollback. En `false` (taller)
  /// la lista cambia cuando el repositorio confirma (pesimista).
  final bool optimistic;

  /// Último resumen confirmado por el repositorio (stream o escritura). Es
  /// el destino del rollback: si llegó un cambio remoto mientras se
  /// esperaba, se vuelve a ese y no a una foto vieja.
  WalletSummary? _confirmed;

  /// Mensajes estables que la interfaz puede mostrar tal cual. Al vivir en el
  /// bloc, las pruebas verifican el texto sin duplicarlo.
  static const String loadFailureMessage =
      'No se pudieron cargar los movimientos.';
  static const String addFailureMessage = 'No se pudo registrar el movimiento.';
  static const String updateFailureMessage =
      'No se pudo actualizar el movimiento.';
  static const String removeFailureMessage =
      'No se pudo eliminar el movimiento.';
  static const String trashFailureMessage = 'No se pudo mover a la papelera.';
  static const String restoreFailureMessage =
      'No se pudo restaurar el movimiento.';
  static const String clearFailureMessage = 'No se pudo vaciar el historial.';

  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;
    _confirmed = null;
    emit(const MovementsLoading());
    await emit.forEach<WalletSummary>(
      _repository.watchSummary(),
      onData: (summary) {
        _confirmed = summary;
        return _readyFrom(summary);
      },
      onError: (_, _) =>
          MovementsFailure(loadFailureMessage, previous: _lastReady),
    );
  }

  Future<void> _onAdded(MovementAdded event, Emitter<MovementsState> emit) {
    return _write(
      emit,
      addFailureMessage,
      () => _repository.addMovement(event.movement),
      project: (summary) => summary.withAdded(event.movement),
    );
  }

  Future<void> _onUpdated(MovementUpdated event, Emitter<MovementsState> emit) {
    return _write(
      emit,
      updateFailureMessage,
      () => _repository.updateMovement(event.movement),
      project: (summary) => summary.withReplaced(event.movement),
    );
  }

  Future<void> _onRemoved(MovementRemoved event, Emitter<MovementsState> emit) {
    return _execute(
      emit,
      removeFailureMessage,
      () => _repository.removeMovement(event.movementId),
    );
  }

  Future<void> _onTrashed(MovementTrashed event, Emitter<MovementsState> emit) {
    return _write(
      emit,
      trashFailureMessage,
      () => _repository.softDelete(event.movementId),
      project: (summary) => summary.without(event.movementId),
    );
  }

  /// Restaurar es pesimista: el movimiento vuelve cuando el stream lo trae
  /// (la pantalla de papelera lo quita en ese momento).
  Future<void> _onRestored(
    MovementRestored event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(
      emit,
      restoreFailureMessage,
      () => _repository.restore(event.movementId),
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

  /// Reto 2 (S6): la búsqueda tampoco va al repositorio. Firestore no busca
  /// subcadenas; el resumen del usuario ya está en memoria.
  void _onSearchChanged(
    MovementsSearchChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(query: event.query));
    }
  }

  /// Último estado listo conocido, sin el indicador de guardado. Es `null`
  /// antes de la primera carga y durante una carga completa.
  MovementsReady? get _lastReady => switch (state) {
    MovementsReady ready => ready.copyWith(isSaving: false),
    MovementsFailure(:final previous) => previous,
    _ => null,
  };

  /// Estado listo con [summary] que conserva lo que el usuario está mirando
  /// (filtro, búsqueda) y el estado de sincronización en curso.
  MovementsReady _readyFrom(WalletSummary summary, {SyncStatus? sync}) {
    final previous = _lastReady;
    return MovementsReady(
      summary,
      filter: previous?.filter ?? MovementFilter.all,
      query: previous?.query ?? '',
      sync:
          sync ??
          (previous?.sync == SyncStatus.pending
              ? SyncStatus.pending
              : SyncStatus.synced),
    );
  }

  /// Alta, edición y papelera: pesimista u optimista según [optimistic].
  Future<void> _write(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation, {
    required WalletSummary Function(WalletSummary) project,
  }) {
    final current = state;
    if (!optimistic || current is! MovementsReady) {
      _markSaving(emit);
      return _execute(emit, failureMessage, operation);
    }
    return _optimistic(emit, current, failureMessage, operation, project);
  }

  /// Reto 1 (S6): 1) la lista cambia ya ([SyncStatus.pending]); 2) se llama
  /// al repositorio; 3a) si responde, se muestra lo confirmado; 3b) si
  /// falla, se vuelve al último resumen confirmado y se avisa. La interfaz
  /// nunca se queda con un dato que el repositorio no tiene.
  Future<void> _optimistic(
    Emitter<MovementsState> emit,
    MovementsReady current,
    String failureMessage,
    Future<WalletSummary> Function() operation,
    WalletSummary Function(WalletSummary) project,
  ) async {
    if (emit.isDone) return;
    final base = current.copyWith(isSaving: false);
    emit(
      base.copyWith(
        summary: project(current.summary),
        sync: SyncStatus.pending,
      ),
    );
    try {
      final summary = await operation();
      if (emit.isDone) return;
      _confirmed = summary;
      emit(_readyFrom(summary, sync: SyncStatus.synced));
    } on Exception {
      if (emit.isDone) return;
      final rollback = base.copyWith(
        summary: _confirmed ?? current.summary,
        sync: SyncStatus.rolledBack,
      );
      emit(MovementsFailure(failureMessage, previous: rollback));
    }
  }

  /// Reto 2 (S2): si la lista ya está visible, se emite una copia con
  /// `isSaving: true` antes de llamar al repositorio. La lista no desaparece;
  /// solo aparece un indicador. Al terminar, `_execute` emite un
  /// `MovementsReady` nuevo con `isSaving: false`.
  void _markSaving(Emitter<MovementsState> emit) {
    final current = state;
    if (!emit.isDone && current is MovementsReady) {
      emit(current.copyWith(isSaving: true));
    }
  }

  /// Patrón común de las escrituras pesimistas: ejecutar, emitir el resumen
  /// o emitir un estado de error. La interfaz nunca ve la excepción
  /// original: ve un mensaje que puede mostrar.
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
      _confirmed = summary;
      // Reto 4 (S2): el filtro elegido se conserva tras cada operación.
      emit(_readyFrom(summary, sync: SyncStatus.synced));
    } on Exception {
      if (emit.isDone) return;
      emit(MovementsFailure(failureMessage, previous: previous));
    }
  }
}
