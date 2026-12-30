import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

/// Caché de la última respuesta válida del clima (Reto 2, Sesión 7).
///
/// Guarda exclusivamente datos públicos de la entidad [Weather]; nunca
/// almacena credenciales ni claves de API (`--dart-define`).
abstract interface class WeatherCache {
  Weather? loadLastWeather();
  Future<void> saveLastWeather(Weather weather);
}

/// Implementación ligera en memoria (útil para pruebas o fallback).
class InMemoryWeatherCache implements WeatherCache {
  InMemoryWeatherCache([this._last]);

  Weather? _last;

  @override
  Weather? loadLastWeather() => _last;

  @override
  Future<void> saveLastWeather(Weather weather) async {
    _last = weather;
  }
}

/// Implementación persistente sobre [SharedPreferences].
class SharedPreferencesWeatherCache implements WeatherCache {
  SharedPreferencesWeatherCache(this._prefs);

  static const String cacheKey = 'weather_last_cache_v1';

  final SharedPreferences _prefs;

  @override
  Weather? loadLastWeather() {
    try {
      final raw = _prefs.getString(cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return null;
      final city = map['city'];
      final temp = map['temperatureC'];
      final wind = map['windSpeedKmh'];
      final code = map['weatherCode'];
      final cond = map['condition'];
      final time = map['observedAt'];
      if (city is! String ||
          temp is! num ||
          wind is! num ||
          code is! num ||
          cond is! String ||
          time is! String) {
        return null;
      }
      final observedAt = DateTime.tryParse(time);
      if (observedAt == null) return null;
      return Weather(
        city: city,
        temperatureC: temp.toDouble(),
        windSpeedKmh: wind.toDouble(),
        weatherCode: code.toInt(),
        condition: cond,
        observedAt: observedAt,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveLastWeather(Weather weather) async {
    final payload = jsonEncode({
      'city': weather.city,
      'temperatureC': weather.temperatureC,
      'windSpeedKmh': weather.windSpeedKmh,
      'weatherCode': weather.weatherCode,
      'condition': weather.condition,
      'observedAt': weather.observedAt.toIso8601String(),
    });
    await _prefs.setString(cacheKey, payload);
  }
}
