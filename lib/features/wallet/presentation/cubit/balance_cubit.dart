import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/balance_state.dart';

/// Cubit que carga el resumen de la billetera (Reto 3).
///
/// Es el único que habla con [WalletRepository]; la pantalla solo observa
/// estados y llama a [load], [retry] o [refresh].
class BalanceCubit extends Cubit<BalanceState> {
  BalanceCubit(this._repository) : super(const BalanceInitial());

  final WalletRepository _repository;

  static const String failureMessage =
      'No se pudo cargar el resumen de la billetera.';

  /// Carga inicial: muestra el indicador y consulta el repositorio.
  Future<void> load() async {
    emit(const BalanceLoading());
    await _fetch();
  }

  /// Reintento desde el estado de error: vuelve a consultar mostrando carga.
  Future<void> retry() => load();

  /// Recarga con «deslizar para actualizar». Si ya hay datos, se conservan en
  /// pantalla mientras el `RefreshIndicator` muestra su propio indicador.
  Future<void> refresh() async {
    if (state is! BalanceSuccess) {
      emit(const BalanceLoading());
    }
    await _fetch();
  }

  Future<void> _fetch() async {
    try {
      final summary = await _repository.loadSummary();
      // El Cubit pudo cerrarse mientras se esperaba (por ejemplo, al salir de
      // la pantalla). Emitir en un Cubit cerrado lanza StateError.
      if (isClosed) return;
      emit(BalanceSuccess(summary));
    } catch (_) {
      if (isClosed) return;
      emit(const BalanceFailure(failureMessage));
    }
  }
}
