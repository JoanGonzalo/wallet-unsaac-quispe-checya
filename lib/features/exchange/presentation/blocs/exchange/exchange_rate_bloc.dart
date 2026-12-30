import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_rate_event.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_rate_state.dart';

/// Bloc que consulta el tipo de cambio USD → PEN de forma independiente.
class ExchangeRateBloc extends Bloc<ExchangeRateEvent, ExchangeRateState> {
  ExchangeRateBloc({required this.repository})
    : super(const ExchangeRateInitial()) {
    on<ExchangeRateRequested>(_onRequested);
    on<ExchangeRateRetryRequested>(_onRequested);
  }

  final ExchangeRateRepository repository;

  Future<void> _onRequested(
    ExchangeRateEvent event,
    Emitter<ExchangeRateState> emit,
  ) async {
    if (state is ExchangeRateLoading) return;
    emit(const ExchangeRateLoading());
    try {
      final rate = await repository.fetchUsdToPen();
      if (emit.isDone) return;
      emit(ExchangeRateReady(rate));
    } on ExchangeException catch (error) {
      if (emit.isDone) return;
      emit(ExchangeRateFailure(error.message, error.reason));
    } on Exception {
      if (emit.isDone) return;
      emit(
        const ExchangeRateFailure(
          ExchangeMessages.unknown,
          ExchangeFailureReason.unknown,
        ),
      );
    }
  }
}
