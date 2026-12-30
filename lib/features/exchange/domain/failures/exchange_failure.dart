/// Motivos por los que la consulta de tipo de cambio puede fallar.
enum ExchangeFailureReason {
  network,
  timeout,
  notFound,
  server,
  invalidResponse,
  unknown,
}

class ExchangeException implements Exception {
  const ExchangeException(this.reason, this.message);

  final ExchangeFailureReason reason;
  final String message;

  @override
  String toString() => 'ExchangeException(${reason.name}): $message';
}

abstract final class ExchangeMessages {
  static const String network =
      'Sin conexión para consultar el tipo de cambio.';
  static const String timeout =
      'El servicio de tipo de cambio tardó demasiado.';
  static const String notFound = 'No se encontró la cotización solicitada.';
  static const String server =
      'El servicio de tipo de cambio no está disponible.';
  static const String invalidResponse =
      'La respuesta de tipo de cambio no tiene el formato esperado.';
  static const String unknown =
      'Ocurrió un error inesperado al consultar el tipo de cambio.';
}
