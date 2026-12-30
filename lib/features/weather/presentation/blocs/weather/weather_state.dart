import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

sealed class WeatherState extends Equatable {
  const WeatherState();

  @override
  List<Object?> get props => const [];
}

final class WeatherInitial extends WeatherState {
  const WeatherInitial();
}

final class WeatherLoading extends WeatherState {
  const WeatherLoading();
}

final class WeatherReady extends WeatherState {
  const WeatherReady(
    this.weather, {
    this.isStale = false,
    this.staleMessage,
  });

  final Weather weather;

  /// Reto 2 (S7): `true` cuando se muestra el último dato en caché tras un fallo.
  final bool isStale;
  final String? staleMessage;

  @override
  List<Object?> get props => [weather, isStale, staleMessage];
}

final class WeatherFailure extends WeatherState {
  const WeatherFailure(this.message, this.reason);

  final String message;
  final WeatherFailureReason reason;

  @override
  List<Object?> get props => [message, reason];
}
