import 'package:equatable/equatable.dart';

/// Cotización de divisas (Reto 1, Sesión 7).
class ExchangeRate extends Equatable {
  const ExchangeRate({
    required this.baseCurrency,
    required this.targetCurrency,
    required this.rate,
    required this.updatedLabel,
  });

  final String baseCurrency;
  final String targetCurrency;
  final double rate;
  final String updatedLabel;

  /// Convierte un importe expresado en [targetCurrency] (p. ej. PEN) a [baseCurrency] (USD).
  double convertFromTarget(double amountInTarget) =>
      rate <= 0 ? 0 : amountInTarget / rate;

  @override
  List<Object?> get props => [baseCurrency, targetCurrency, rate, updatedLabel];
}
