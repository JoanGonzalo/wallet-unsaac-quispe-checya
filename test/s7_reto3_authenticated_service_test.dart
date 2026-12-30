import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/authenticated_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

const _json = {
  'current': {
    'time': '2026-12-30T15:30',
    'temperature_2m': 14.5,
    'wind_speed_10m': 2.3,
    'weather_code': 3,
  },
};

void main() {
  group('Reto 3 (S7) · Servicio autenticado con Bearer y manejo 401/403', () {
    test('envía Authorization: Bearer con la clave inyectada', () async {
      String? seenAuth;
      final client = MockClient((request) async {
        seenAuth = request.headers['Authorization'];
        expect(
          AuthenticatedWeatherRepository.hasBearerHeader(request),
          isTrue,
        );
        return http.Response(jsonEncode(_json), 200);
      });

      final repo = AuthenticatedWeatherRepository(
        client: client,
        endpoint: Uri.parse('https://auth-api.example/v1/forecast'),
        apiKey: 'demo-token-123',
        retryDelay: Duration.zero,
      );

      final weather = await repo.fetchCurrentWeather();
      expect(seenAuth, 'Bearer demo-token-123');
      expect(weather.temperatureC, 14.5);
      // toString jamás expone la clave real.
      expect(repo.toString(), isNot(contains('demo-token-123')));
    });

    test('sin clave configurada falla con unauthorized sin llamar a la red', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response(jsonEncode(_json), 200);
      });

      final repo = AuthenticatedWeatherRepository(
        client: client,
        endpoint: Uri.parse('https://auth-api.example/v1/forecast'),
        apiKey: '',
        retryDelay: Duration.zero,
      );

      await expectLater(
        repo.fetchCurrentWeather(),
        throwsA(
          isA<WeatherException>().having(
            (e) => e.reason,
            'reason',
            WeatherFailureReason.unauthorized,
          ),
        ),
      );
      expect(calls, 0);
    });

    test('maneja 401 con mensaje específico y sin reintentar', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('invalid token', 401);
      });

      final repo = AuthenticatedWeatherRepository(
        client: client,
        endpoint: Uri.parse('https://auth-api.example/v1/forecast'),
        apiKey: 'bad-token',
        maxRetries: 2,
        retryDelay: Duration.zero,
      );

      await expectLater(
        repo.fetchCurrentWeather(),
        throwsA(
          isA<WeatherException>()
              .having(
                (e) => e.reason,
                'reason',
                WeatherFailureReason.unauthorized,
              )
              .having((e) => e.message, 'message', WeatherMessages.unauthorized),
        ),
      );
      expect(calls, 1);
    });

    test('maneja 403 con motivo forbidden y sin reintentar', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('forbidden scope', 403);
      });

      final repo = AuthenticatedWeatherRepository(
        client: client,
        endpoint: Uri.parse('https://auth-api.example/v1/forecast'),
        apiKey: 'restricted-token',
        maxRetries: 2,
        retryDelay: Duration.zero,
      );

      await expectLater(
        repo.fetchCurrentWeather(),
        throwsA(
          isA<WeatherException>()
              .having((e) => e.reason, 'reason', WeatherFailureReason.forbidden)
              .having((e) => e.message, 'message', WeatherMessages.forbidden),
        ),
      );
      expect(calls, 1);
    });

    test('ApiConfig no almacena claves hardcodeadas por defecto', () {
      expect(ApiConfig.openMeteoApiKey, isEmpty);
      expect(ApiConfig.authServiceApiKey, isEmpty);
    });
  });
}
