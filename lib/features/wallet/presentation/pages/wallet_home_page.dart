import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/display_name_dialog.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/user_bar.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/firebase_status_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_edit_dialog.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/live_sync_badge.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/seed_color_picker.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/theme_mode_button.dart';

/// Pantalla principal de Wallet UNSAAC.
///
/// Sesión 2: es un `StatelessWidget` sin `FutureBuilder` ni `setState` de
/// datos. Traduce cada [MovementsState] a una vista con un `switch`
/// exhaustivo y convierte las acciones del usuario en eventos del bloc.
class WalletHomePage extends StatelessWidget {
  const WalletHomePage({super.key, required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  static const Key loadingKey = Key('movements-loading');
  static const String clearMenuLabel = 'Vaciar historial';
  static const String logoutMenuLabel = 'Cerrar sesión';
  static const String editNameMenuLabel = 'Editar nombre';

  /// Sesión 3: el cierre pide confirmación y envía `AuthLogoutRequested`; el
  /// `AuthGate` vuelve al acceso cuando la sesión queda cerrada.
  /// Reto 2 (S3): edita el nombre para mostrar.
  Future<void> _editName(BuildContext context) async {
    final bloc = context.read<AuthBloc>();
    final state = bloc.state;
    if (state is! AuthAuthenticated) return;
    final name = await DisplayNameDialog.show(
      context,
      state.user.displayName ?? '',
    );
    if (name == null) return;
    bloc.add(AuthDisplayNameChanged(name));
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Tendrás que volver a ingresar con tu correo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    context.read<AuthBloc>().add(const AuthLogoutRequested());
  }

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Vaciar historial?'),
        content: const Text('Se eliminarán todos los movimientos registrados.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Vaciar'),
          ),
        ],
      ),
    );
    // El usuario pudo navegar mientras el diálogo estaba abierto.
    if (confirmed != true || !context.mounted) return;
    context.read<MovementsBloc>().add(const MovementsCleared());
  }

  static const String retryLabel = 'Reintentar';

  static WalletSummary? _summaryOf(MovementsState state) => switch (state) {
    MovementsReady(:final summary) => summary,
    MovementsFailure(:final previous?) => previous.summary,
    _ => null,
  };

  static bool _shouldRebuildView(
    MovementsState previous,
    MovementsState current,
  ) {
    final sameView =
        previous.runtimeType == current.runtimeType ||
        (_summaryOf(previous) != null && _summaryOf(current) != null);
    return !sameView || _summaryOf(previous) != _summaryOf(current);
  }

  void _showFailure(BuildContext context, MovementsState state) {
    if (state is! MovementsFailure) return;
    final bloc = context.read<MovementsBloc>();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(state.message),
          // Con una acción, Flutter 3.47 mantiene el SnackBar hasta que el
          // usuario lo cierra (`persist`). Se fuerza el cierre automático
          // para que un fallo viejo no tape la lista.
          persist: false,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: retryLabel,
            onPressed: () => bloc.add(const MovementsStarted()),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Icon(
              Icons.account_balance_wallet_rounded,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            const Text(
              'Wallet UNSAAC',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(52),
          child: UserBar(),
        ),
        actions: [
          const SeedColorButton(),
          const ThemeModeButton(),
          PopupMenuButton<String>(
            tooltip: 'Más opciones',
            onSelected: (value) {
              if (value == clearMenuLabel) _confirmClear(context);
              if (value == logoutMenuLabel) _confirmLogout(context);
              if (value == editNameMenuLabel) _editName(context);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: editNameMenuLabel,
                child: ListTile(
                  leading: Icon(Icons.badge_outlined),
                  title: Text(editNameMenuLabel),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: clearMenuLabel,
                child: ListTile(
                  leading: Icon(Icons.delete_sweep_outlined),
                  title: Text(clearMenuLabel),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: logoutMenuLabel,
                child: ListTile(
                  leading: Icon(Icons.logout_rounded),
                  title: Text(logoutMenuLabel),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      // Reto 3 (S2): cada fallo nuevo se anuncia una sola vez con un
      // SnackBar que permite reintentar.
      body: BlocListener<MovementsBloc, MovementsState>(
        listenWhen: (previous, current) =>
            current is MovementsFailure && previous != current,
        listener: _showFailure,
        child: BlocBuilder<MovementsBloc, MovementsState>(
          // Reto 4 (S2): cambiar el filtro o el indicador de guardado no
          // reconstruye la vista completa (ni la tarjeta de saldo); de eso
          // se encargan los BlocSelector internos.
          buildWhen: _shouldRebuildView,
          builder: (context, state) => switch (state) {
            MovementsInitial() || MovementsLoading() => const Center(
              child: CircularProgressIndicator(
                key: loadingKey,
                semanticsLabel: 'Cargando movimientos',
              ),
            ),
            // Fallo de escritura: la lista se conserva.
            MovementsFailure(previous: final MovementsReady previous) =>
              _SummaryView(
                summary: previous.summary,
                firebaseStatus: firebaseStatus,
              ),
            // Fallo de la carga inicial: vista de error completa.
            MovementsFailure(:final message) => _ErrorView(
              message: message,
              onRetry: () =>
                  context.read<MovementsBloc>().add(const MovementsStarted()),
            ),
            MovementsReady(:final summary) => _SummaryView(
              summary: summary,
              firebaseStatus: firebaseStatus,
            ),
          },
        ),
      ),
    );
  }
}

/// Contenido del estado listo: saldo, acciones y movimientos.
class _SummaryView extends StatelessWidget {
  const _SummaryView({required this.summary, required this.firebaseStatus});

  final WalletSummary summary;
  final FirebaseStatus firebaseStatus;

  static const Key savingKey = Key('movements-saving');
  static const Key filterKey = Key('movements-filter');

  /// Movimiento de demostración con identificador único. En un producto real
  /// el identificador lo genera el backend o un UUID.
  static Movement _demoMovement(MovementType type) {
    final now = DateTime.now();
    final isIncome = type == MovementType.income;
    return Movement(
      id: 'tx-${now.microsecondsSinceEpoch}',
      title: isIncome ? 'Ingreso de demostración' : 'Egreso de demostración',
      category: isIncome ? 'Ingreso extra' : 'Varios',
      amount: isIncome ? 50 : 25,
      type: type,
      date: DateTime(now.year, now.month, now.day),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bloc = context.read<MovementsBloc>();

    // Reto 2 de la Sesión 1: ocultar/mostrar solo cambia la presentación.
    return BlocBuilder<PrivacyCubit, PrivacyState>(
      builder: (context, privacy) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Hola, estudiante UNSAAC',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Este es el resumen de tus finanzas en noviembre de 2026.',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          BalanceCard(
            summary: summary,
            hideBalance: privacy.hideBalance,
            onToggleVisibility: () => context.read<PrivacyCubit>().toggle(),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => bloc.add(
                    MovementAdded(_demoMovement(MovementType.income)),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Ingreso'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => bloc.add(
                    MovementAdded(_demoMovement(MovementType.expense)),
                  ),
                  icon: const Icon(Icons.remove_rounded),
                  label: const Text('Egreso'),
                ),
              ),
            ],
          ),
          // Reto 2 (S2): indicador de guardado sin reemplazar la lista.
          BlocSelector<MovementsBloc, MovementsState, bool>(
            selector: (state) => state is MovementsReady && state.isSaving,
            builder: (context, isSaving) => SizedBox(
              height: 28,
              child: isSaving
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        LinearProgressIndicator(key: savingKey),
                        SizedBox(height: 4),
                        Text('Guardando...', style: TextStyle(fontSize: 12)),
                      ],
                    )
                  : null,
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Últimos movimientos',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              // Sesión 5: StreamBuilder sobre watchSummary().
              const LiveSyncBadge(),
            ],
          ),
          const SizedBox(height: 8),
          if (summary.isEmpty)
            const _EmptyMovements()
          else
            // Reto 4 (S2): solo el filtro y la lista dependen del filtro.
            BlocSelector<MovementsBloc, MovementsState, MovementFilter>(
              selector: (state) => switch (state) {
                MovementsReady(:final filter) => filter,
                MovementsFailure(:final previous?) => previous.filter,
                _ => MovementFilter.all,
              },
              builder: (context, filter) {
                final visible = MovementsReady(
                  summary,
                  filter: filter,
                ).visibleMovements;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<MovementFilter>(
                      key: filterKey,
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: MovementFilter.all,
                          label: Text('Todos'),
                        ),
                        ButtonSegment(
                          value: MovementFilter.income,
                          label: Text('Ingresos'),
                          icon: Icon(Icons.south_west_rounded),
                        ),
                        ButtonSegment(
                          value: MovementFilter.expense,
                          label: Text('Egresos'),
                          icon: Icon(Icons.north_east_rounded),
                        ),
                      ],
                      selected: {filter},
                      onSelectionChanged: (selection) =>
                          bloc.add(MovementsFilterChanged(selection.first)),
                    ),
                    const SizedBox(height: 12),
                    if (visible.isEmpty)
                      const _EmptyMovements(
                        message: 'No hay movimientos de este tipo.',
                      ),
                    for (final movement in visible) ...[
                      MovementTile(
                        key: ValueKey(movement.id),
                        movement: movement,
                        hideAmount: privacy.hideBalance,
                        onDelete: () => bloc.add(MovementRemoved(movement.id)),
                        // Sesión 4: detalle por ruta nombrada con parámetro.
                        onTap: () => context.pushNamed(
                          AppRoutes.movementName,
                          pathParameters: {'id': movement.id},
                        ),
                        onEdit: () async {
                          final edited = await MovementEditDialog.show(
                            context,
                            movement,
                          );
                          if (edited != null && edited != movement) {
                            bloc.add(MovementUpdated(edited));
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
          const SizedBox(height: 12),
          FirebaseStatusCard(status: firebaseStatus),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Datos de demostración · Wallet UNSAAC 1.0.0',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: scheme.error),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Revisa la conexión y vuelve a intentarlo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyMovements extends StatelessWidget {
  const _EmptyMovements({this.message = 'Todavía no registraste movimientos.'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 40,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
