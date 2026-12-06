import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Reto 4 (S2): qué movimientos mira el usuario. Es estado de presentación,
/// no del dominio: `WalletSummary` no sabe qué está mirando el usuario.
enum MovementFilter { all, income, expense }

/// Reto 1 (S6): estado de sincronización de la actualización optimista.
///
/// * [synced]: lo que se ve coincide con lo último confirmado.
/// * [pending]: la lista ya muestra el cambio, falta la respuesta.
/// * [rolledBack]: la escritura falló y se volvió al resumen confirmado.
enum SyncStatus { synced, pending, rolledBack }

/// Reto 2 (S6): normaliza para buscar sin distinguir mayúsculas ni tildes.
String normalizeForSearch(String text) {
  const from = 'áéíóúüñ';
  const to = 'aeiouun';
  final lower = text.toLowerCase().trim();
  final buffer = StringBuffer();
  for (final char in lower.split('')) {
    final i = from.indexOf(char);
    buffer.write(i == -1 ? char : to[i]);
  }
  return buffer.toString();
}

/// Estados que el [MovementsBloc] puede emitir.
///
/// La jerarquía es sellada y exclusiva: en un instante el bloc está en una de
/// estas cuatro situaciones, nunca en dos. Cada subtipo lleva solo los datos
/// que necesita, de modo que la interfaz no tenga que revisar banderas
/// opcionales ni desreferenciar valores nulos.
sealed class MovementsState extends Equatable {
  const MovementsState();

  @override
  List<Object?> get props => const [];
}

/// Estado anterior a la primera carga.
final class MovementsInitial extends MovementsState {
  const MovementsInitial();
}

/// Hay una operación de lectura en curso.
final class MovementsLoading extends MovementsState {
  const MovementsLoading();
}

/// El resumen está disponible. Guarda el resumen completo y no el saldo: los
/// totales se calculan en el dominio y no se duplica la verdad.
///
/// Reto 2 (S2): [isSaving] indica que hay una escritura en curso sin quitar
/// la lista de la pantalla. Forma parte de [props], así dos emisiones con el
/// mismo valor se descartan.
final class MovementsReady extends MovementsState {
  const MovementsReady(
    this.summary, {
    this.isSaving = false,
    this.filter = MovementFilter.all,
    this.query = '',
    this.sync = SyncStatus.synced,
  });

  final WalletSummary summary;
  final bool isSaving;

  /// Reto 4 (S2): filtro activo. El saldo siempre se calcula sobre
  /// [summary] completo; el filtro solo decide qué filas se muestran.
  final MovementFilter filter;

  /// Reto 2 (S6): texto de búsqueda sobre título o categoría. Igual que el
  /// filtro, es presentación: se aplica en memoria sobre el resumen que ya
  /// llegó por el stream y no cambia el saldo.
  final String query;

  /// Reto 1 (S6): ¿lo que se ve ya fue confirmado por el repositorio?
  final SyncStatus sync;

  /// `true` si el filtro o la búsqueda ocultan movimientos.
  bool get isFiltering =>
      filter != MovementFilter.all || query.trim().isNotEmpty;

  /// Movimientos que la lista debe mostrar según [filter] y [query].
  List<Movement> get visibleMovements {
    final needle = normalizeForSearch(query);
    return [
      for (final movement in summary.movements)
        if (_matchesType(movement) &&
            (needle.isEmpty ||
                normalizeForSearch(movement.title).contains(needle) ||
                normalizeForSearch(movement.category).contains(needle)))
          movement,
    ];
  }

  bool _matchesType(Movement movement) => switch (filter) {
    MovementFilter.all => true,
    MovementFilter.income => movement.isIncome,
    MovementFilter.expense => !movement.isIncome,
  };

  MovementsReady copyWith({
    WalletSummary? summary,
    bool? isSaving,
    MovementFilter? filter,
    String? query,
    SyncStatus? sync,
  }) {
    return MovementsReady(
      summary ?? this.summary,
      isSaving: isSaving ?? this.isSaving,
      filter: filter ?? this.filter,
      query: query ?? this.query,
      sync: sync ?? this.sync,
    );
  }

  @override
  List<Object?> get props => [summary, isSaving, filter, query, sync];
}

/// La última operación falló. Guarda un mensaje para el usuario, no la
/// excepción: el detalle técnico no se muestra en pantalla.
///
/// Reto 3 (S2): [previous] conserva el último estado listo cuando falla una
/// escritura (alta, edición, baja o limpieza). Así la pantalla mantiene la
/// lista visible y solo muestra un SnackBar; en la carga inicial no hay
/// estado previo y se muestra la vista de error completa.
final class MovementsFailure extends MovementsState {
  const MovementsFailure(this.message, {this.previous});

  final String message;
  final MovementsReady? previous;

  @override
  List<Object?> get props => [message, previous];
}
