import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';

/// Contrato del servicio externo de tipo de cambio (Reto 1, S7).
abstract interface class ExchangeRateRepository {
  Future<ExchangeRate> fetchUsdToPen();
}
