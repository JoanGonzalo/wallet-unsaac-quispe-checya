import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/weather/data/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

/// Bloc que gobierna la consulta del clima externo.
class WeatherBloc extends Bloc<WeatherEvent, WeatherState> {
  WeatherBloc({required this.repository, this.cache})
    : super(const WeatherInitial()) {
    on<WeatherRequested>(_onRequested);
    on<WeatherRetryRequested>(_onRequested);
  }

  final WeatherRepository repository;
  final WeatherCache? cache;

  Future<void> _onRequested(
    WeatherEvent event,
    Emitter<WeatherState> emit,
  ) async {
    if (state is WeatherLoading) return;
    emit(const WeatherLoading());
    try {
      final weather = await repository.fetchCurrentWeather();
      await cache?.saveLastWeather(weather);
      if (emit.isDone) return;
      emit(WeatherReady(weather));
    } on WeatherException catch (error) {
      if (emit.isDone) return;
      final cached = cache?.loadLastWeather();
      if (cached != null) {
        emit(
          WeatherReady(cached, isStale: true, staleMessage: error.message),
        );
      } else {
        emit(WeatherFailure(error.message, error.reason));
      }
    } on Exception {
      if (emit.isDone) return;
      final cached = cache?.loadLastWeather();
      if (cached != null) {
        emit(
          WeatherReady(
            cached,
            isStale: true,
            staleMessage: WeatherMessages.unknown,
          ),
        );
      } else {
        emit(
          const WeatherFailure(
            WeatherMessages.unknown,
            WeatherFailureReason.unknown,
          ),
        );
      }
    }
  }
}
