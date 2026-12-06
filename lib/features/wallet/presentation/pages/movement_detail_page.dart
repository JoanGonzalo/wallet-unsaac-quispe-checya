import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/utils/masked_amount.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';

/// Detalle de un movimiento abierto por `/movement/:id` (Sesión 4).
///
/// Busca el movimiento en [MovementsBloc]: si los datos aún cargan muestra
/// una espera; si el id no existe, un estado vacío con salida.
class MovementDetailPage extends StatelessWidget {
  const MovementDetailPage({super.key, required this.movementId});

  final String movementId;

  static const Key notFoundKey = Key('movement-not-found');
  static const String notFoundTitle = 'Movimiento no encontrado';

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.homeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MovementsBloc>().state;
    final summary = switch (state) {
      MovementsReady(:final summary) => summary,
      MovementsFailure(:final previous?) => previous.summary,
      _ => null,
    };
    final movement = summary?.movements
        .where((m) => m.id == movementId)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => _back(context)),
        title: const Text('Detalle del movimiento'),
      ),
      body: switch ((summary, movement)) {
        (null, _) => const Center(child: CircularProgressIndicator()),
        (_, null) => _NotFound(id: movementId, onBack: () => _back(context)),
        (_, final Movement m) => _Details(movement: m),
      },
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.movement});

  final Movement movement;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hide = context.select<PrivacyCubit, bool>(
      (cubit) => cubit.state.hideBalance,
    );
    final color = movement.isIncome ? Colors.green.shade700 : scheme.error;
    final amount =
        '${movement.isIncome ? '+' : '-'} '
        '${MoneyFormat.soles(movement.amount)}';

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: color.withValues(alpha: 0.12),
          foregroundColor: color,
          child: Icon(
            movement.isIncome
                ? Icons.south_west_rounded
                : Icons.north_east_rounded,
            size: 36,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          movement.title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          hide ? kMaskedAmount : amount,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 24),
        Card(
          elevation: 0,
          color: scheme.surfaceContainerHighest,
          child: Column(
            children: [
              _Row('Tipo', movement.isIncome ? 'Ingreso' : 'Egreso'),
              _Row('Categoría', movement.category),
              _Row('Fecha', formatShortDate(movement.date)),
              _Row('Identificador', movement.id),
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(title: Text(label), trailing: Text(value));
  }
}

class _NotFound extends StatelessWidget {
  const _NotFound({required this.id, required this.onBack});

  final String id;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      key: MovementDetailPage.notFoundKey,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_long_outlined, size: 64),
            const SizedBox(height: 12),
            Text(
              MovementDetailPage.notFoundTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'No existe un movimiento con el identificador «$id».',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onBack, child: const Text('Volver')),
          ],
        ),
      ),
    );
  }
}
