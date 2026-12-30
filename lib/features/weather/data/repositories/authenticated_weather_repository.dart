import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';

/// Repositorio para un servicio meteorológico autenticado con Bearer token
/// (Reto 3, Sesión 7).
///
/// La clave se inyecta exclusivamente con `--dart-define=AUTH_SERVICE_API_KEY=...`
/// (o por constructor en pruebas). Nunca se almacena en el repositorio ni en
/// preferencias locales.
class AuthenticatedWeatherRepository extends OpenMeteoWeatherRepository {
  AuthenticatedWeatherRepository({
    super.client,
    Uri? endpoint,
    String? apiKey,
    super.timeout,
    super.maxRetries,
    super.retryDelay,
  }) : super(
         endpoint: endpoint ?? _defaultAuthEndpoint(),
         apiKey: apiKey ?? ApiConfig.authServiceApiKey,
         requireApiKey: true,
       );

  static Uri _defaultAuthEndpoint() {
    final base = Uri.parse(ApiConfig.authServiceBaseUrl);
    return base.replace(
      path: '${base.path}/v1/forecast',
      queryParameters: {
        'latitude': ApiConfig.cuscoLatitude.toString(),
        'longitude': ApiConfig.cuscoLongitude.toString(),
        'current':
            'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
        'timezone': 'America/Lima',
      },
    );
  }

  /// Verifica el encabezado de autorización esperado sin exponer el valor real.
  static bool hasBearerHeader(http.BaseRequest request) {
    final auth = request.headers['Authorization'] ?? '';
    return auth.startsWith('Bearer ') && auth.length > 'Bearer '.length;
  }
}
