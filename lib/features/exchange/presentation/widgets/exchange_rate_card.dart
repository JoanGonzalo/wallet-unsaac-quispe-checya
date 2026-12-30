import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_rate_bloc.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_rate_event.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_rate_state.dart';

/// Tarjeta de tipo de cambio USD → PEN (Reto 1, Sesión 7).
///
/// Fuente independiente de Open-Meteo y Firestore: si falla, el clima y el
/// CRUD financiero siguen operando sin interrupción.
class ExchangeRateCard extends StatelessWidget {
  const ExchangeRateCard({super.key, this.balancePen});

  final double? balancePen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: BlocBuilder<ExchangeRateBloc, ExchangeRateState>(
          builder: (context, state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: scheme.secondaryContainer,
                      child: Icon(
                        Icons.currency_exchange_rounded,
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tipo de cambio USD / PEN',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Open ER-API · referencia sin clave',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                switch (state) {
                  ExchangeRateInitial() => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Consulta la cotización referencial USD → PEN.'),
                      const SizedBox(height: 10),
                      FilledButton.tonalIcon(
                        key: const Key('exchange_refresh'),
                        onPressed: () => context.read<ExchangeRateBloc>().add(
                          const ExchangeRateRequested(),
                        ),
                        icon: const Icon(Icons.sync_rounded),
                        label: const Text('Consultar tipo de cambio'),
                      ),
                    ],
                  ),
                  ExchangeRateLoading() => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  ExchangeRateReady(:final rate) => _ReadyExchange(
                    rate: rate,
                    balancePen: balancePen,
                    onRefresh: () => context.read<ExchangeRateBloc>().add(
                      const ExchangeRateRequested(),
                    ),
                  ),
                  ExchangeRateFailure(:final message) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.error_outline_rounded, color: scheme.error),
                          const SizedBox(width: 8),
                          Expanded(child: Text(message)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      FilledButton.tonalIcon(
                        key: const Key('exchange_retry'),
                        onPressed: () => context.read<ExchangeRateBloc>().add(
                          const ExchangeRateRetryRequested(),
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Reintentar'),
                      ),
                    ],
                  ),
                },
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ReadyExchange extends StatelessWidget {
  const _ReadyExchange({
    required this.rate,
    required this.onRefresh,
    this.balancePen,
  });

  final ExchangeRate rate;
  final double? balancePen;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final usd = balancePen == null ? null : rate.convertFromTarget(balancePen!);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '1 USD = S/ ${rate.rate.toStringAsFixed(3)}',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (usd != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Saldo referencial: US\$ ${usd.toStringAsFixed(2)}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ],
          ),
        ),
        IconButton(
          key: const Key('exchange_refresh'),
          tooltip: 'Actualizar tipo de cambio',
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}
