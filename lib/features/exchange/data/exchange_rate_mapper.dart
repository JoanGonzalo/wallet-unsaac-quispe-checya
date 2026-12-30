import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';

/// Traduce el JSON de Open ER-API (`https://open.er-api.com/v6/latest/USD`).
abstract final class ExchangeRateMapper {
  static ExchangeRate fromJson(
    Map<String, dynamic> json, {
    String baseCurrency = 'USD',
    String targetCurrency = 'PEN',
  }) {
    final rates = json['rates'];
    if (rates is! Map<String, dynamic>) {
      throw const ExchangeException(
        ExchangeFailureReason.invalidResponse,
        ExchangeMessages.invalidResponse,
      );
    }
    final rawRate = rates[targetCurrency];
    if (rawRate is! num || rawRate <= 0) {
      throw const ExchangeException(
        ExchangeFailureReason.invalidResponse,
        ExchangeMessages.invalidResponse,
      );
    }
    final updated = json['time_last_update_utc'];
    final updatedLabel = updated is String && updated.trim().isNotEmpty
        ? updated.trim()
        : 'Actualizado';
    return ExchangeRate(
      baseCurrency: baseCurrency,
      targetCurrency: targetCurrency,
      rate: rawRate.toDouble(),
      updatedLabel: updatedLabel,
    );
  }
}
