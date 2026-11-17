import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Estados del resumen de la billetera (Reto 3).
///
/// La jerarquía es `sealed`: el compilador obliga a que la interfaz trate los
/// cuatro casos en un `switch`, así ningún estado queda sin representación.
sealed class BalanceState extends Equatable {
  const BalanceState();

  @override
  List<Object?> get props => const [];
}

/// Antes de la primera consulta.
final class BalanceInitial extends BalanceState {
  const BalanceInitial();
}

/// Consulta en curso (carga inicial o reintento).
final class BalanceLoading extends BalanceState {
  const BalanceLoading();
}

/// El repositorio respondió con un resumen.
final class BalanceSuccess extends BalanceState {
  const BalanceSuccess(this.summary);

  final WalletSummary summary;

  @override
  List<Object?> get props => [summary];
}

/// El repositorio falló. [message] es comprensible para el usuario; el
/// detalle técnico no se muestra en pantalla.
final class BalanceFailure extends BalanceState {
  const BalanceFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
