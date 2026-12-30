import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/features/weather/data/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';

import 'helpers/fake_weather_repository.dart';

final Weather _cachedWeather = Weather(
  city: 'Cusco',
  temperatureC: 15.2,
  windSpeedKmh: 3.1,
  weatherCode: 2,
  condition: 'Parcialmente nublado',
  observedAt: DateTime(2026, 12, 30, 10, 0),
);

final Weather _freshWeather = Weather(
  city: 'Cusco',
  temperatureC: 18.4,
  windSpeedKmh: 2.0,
  weatherCode: 0,
  condition: 'Despejado',
  observedAt: DateTime(2026, 12, 30, 12, 0),
);

void main() {
  group('Reto 2 (S7) · SharedPreferencesWeatherCache', () {
    test('guarda y recupera el último clima sin almacenar claves API', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cache = SharedPreferencesWeatherCache(prefs);

      expect(cache.loadLastWeather(), isNull);
      await cache.saveLastWeather(_cachedWeather);

      final restored = cache.loadLastWeather();
      expect(restored, _cachedWeather);

      final raw = prefs.getString(SharedPreferencesWeatherCache.cacheKey)!;
      expect(raw.toLowerCase(), isNot(contains('apikey')));
      expect(raw.toLowerCase(), isNot(contains('authorization')));
      expect(raw.toLowerCase(), isNot(contains('bearer')));
    });

    test('ignora valores corruptos en caché sin lanzar excepción', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesWeatherCache.cacheKey: '{invalido',
      });
      final prefs = await SharedPreferences.getInstance();
      final cache = SharedPreferencesWeatherCache(prefs);
      expect(cache.loadLastWeather(), isNull);
    });
  });

  group('Reto 2 (S7) · WeatherBloc con caché', () {
    blocTest<WeatherBloc, WeatherState>(
      'sin red y con caché emite WeatherReady marcado como desactualizado',
      build: () => WeatherBloc(
        repository: FakeWeatherRepository(
          error: const WeatherException(
            WeatherFailureReason.network,
            WeatherMessages.network,
          ),
        ),
        cache: InMemoryWeatherCache(_cachedWeather),
      ),
      act: (bloc) => bloc.add(const WeatherRequested()),
      expect: () => [
        const WeatherLoading(),
        WeatherReady(
          _cachedWeather,
          isStale: true,
          staleMessage: WeatherMessages.network,
        ),
      ],
    );

    blocTest<WeatherBloc, WeatherState>(
      'al recuperarse la red reemplaza el caché y limpia la marca stale',
      build: () {
        final repo = FakeWeatherRepository(result: _freshWeather);
        final cache = InMemoryWeatherCache(_cachedWeather);
        return WeatherBloc(repository: repo, cache: cache);
      },
      act: (bloc) => bloc.add(const WeatherRetryRequested()),
      expect: () => [
        const WeatherLoading(),
        WeatherReady(_freshWeather),
      ],
    );
  });

  group('Reto 2 (S7) · WeatherCard distingue dato actual vs caché', () {
    testWidgets('muestra marca «Desactualizado» y reintenta al volver la red', (
      tester,
    ) async {
      final repo = FakeWeatherRepository(
        error: const WeatherException(
          WeatherFailureReason.network,
          WeatherMessages.network,
        ),
      );
      final cache = InMemoryWeatherCache(_cachedWeather);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => WeatherBloc(repository: repo, cache: cache),
            child: const Scaffold(body: WeatherCard()),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('weather_refresh')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('weather_stale_badge')), findsOneWidget);
      expect(find.textContaining('Desactualizado'), findsOneWidget);
      expect(find.text('15.2 °C'), findsOneWidget);
      expect(find.byKey(const Key('weather_retry')), findsOneWidget);

      repo.error = null;
      repo.result = _freshWeather;
      await tester.tap(find.byKey(const Key('weather_retry')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('weather_stale_badge')), findsNothing);
      expect(find.text('18.4 °C'), findsOneWidget);
      expect(cache.loadLastWeather(), _freshWeather);
    });
  });
}
