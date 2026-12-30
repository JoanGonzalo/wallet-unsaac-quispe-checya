/// Configuración de servicios externos leída en tiempo de compilación.
///
/// Los valores se inyectan con `--dart-define`; nunca se escriben en el
/// repositorio. Open-Meteo no requiere clave, pero el mecanismo queda listo
/// para un servicio que sí la necesite.
abstract final class ApiConfig {
  static const String openMeteoBaseUrl = String.fromEnvironment(
    'OPEN_METEO_BASE_URL',
    defaultValue: 'https://api.open-meteo.com',
  );

  static const String openMeteoApiKey = String.fromEnvironment(
    'OPEN_METEO_API_KEY',
    defaultValue: '',
  );

  /// Reto 1 (S7): segunda fuente REST pública sin clave (tipo de cambio USD→PEN).
  static const String exchangeRateBaseUrl = String.fromEnvironment(
    'EXCHANGE_RATE_BASE_URL',
    defaultValue: 'https://open.er-api.com',
  );

  /// Reto 3 (S7): servicio autenticado configurado exclusivamente por
  /// `--dart-define` (nunca se escriben secretos en el código ni en Git).
  static const String authServiceBaseUrl = String.fromEnvironment(
    'AUTH_SERVICE_BASE_URL',
    defaultValue: 'https://api.open-meteo.com',
  );

  static const String authServiceApiKey = String.fromEnvironment(
    'AUTH_SERVICE_API_KEY',
    defaultValue: '',
  );

  static const double cuscoLatitude = -13.5318;
  static const double cuscoLongitude = -71.9675;
  static const String cuscoName = 'Cusco';
}
