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
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_form_sheet.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/live_sync_badge.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/seed_color_picker.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/theme_mode_button.dart';
import 'package:wallet_unsaac/features/exchange/presentation/widgets/exchange_rate_card.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';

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
  static const String trashTooltip = 'Papelera';
  static const String trashConfirmLabel = 'Mover a la papelera';
  static const String undoLabel = 'Deshacer';
  static const String trashedMessage = 'Movimiento enviado a la papelera.';

  /// Sesión 6 (Paso 8): la hoja devuelve un movimiento nuevo y la pantalla
  /// envía `MovementAdded`.
  static Future<void> openNewMovement(
    BuildContext context, {
    MovementType type = MovementType.expense,
  }) async {
    final bloc = context.read<MovementsBloc>();
    final created = await MovementFormSheet.show(context, initialType: type);
    if (created != null) bloc.add(MovementAdded(created));
  }

  /// Sesión 6 (Pasos 8 y 9): misma hoja en modo edición; si algo cambió se
  /// envía `MovementUpdated` con el mismo `id`.
  static Future<void> editMovement(
    BuildContext context,
    Movement movement,
  ) async {
    final bloc = context.read<MovementsBloc>();
    final edited = await MovementFormSheet.show(context, movement: movement);
    if (edited != null && edited != movement) bloc.add(MovementUpdated(edited));
  }

  /// Sesión 6 (Paso 10) + Reto 3: confirmación con el título del movimiento.
  /// Solo si el usuario confirma se envía el evento. Con la papelera la baja
  /// es lógica; el borrado definitivo (irreversible) vive en la papelera.
  static Future<void> confirmTrash(
    BuildContext context,
    Movement movement,
  ) async {
    final bloc = context.read<MovementsBloc>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('¿Mover a la papelera?'),
        content: Text(
          '«${movement.title}» dejará de contar en tu saldo. '
          'Podrás restaurarlo desde la papelera.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(trashConfirmLabel),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    bloc.add(MovementTrashed(movement.id));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(trashedMessage),
          persist: false,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: undoLabel,
            onPressed: () => bloc.add(MovementRestored(movement.id)),
          ),
        ),
      );
  }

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
            const Flexible(
              child: Text(
                'Wallet UNSAAC',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
              ),
            ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(52),
          child: UserBar(),
        ),
        actions: [
          // Reto 3 (S6): acceso a la papelera.
          IconButton(
            tooltip: trashTooltip,
            icon: const Icon(Icons.restore_from_trash_outlined),
            onPressed: () => context.pushNamed(AppRoutes.trashName),
          ),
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
      // Sesión 6 (Paso 6): BlocConsumer = pintar el estado (builder) y
      // mostrar un efecto (listener → SnackBar) en un solo widget. Cada fallo
      // nuevo se anuncia una vez (`listenWhen`).
      body: BlocConsumer<MovementsBloc, MovementsState>(
        listenWhen: (previous, current) =>
            current is MovementsFailure && previous != current,
        listener: _showFailure,
        // Filtro, búsqueda, guardado y sincronización no reconstruyen la vista
        // completa; de eso se encargan los BlocSelector internos.
        buildWhen: _shouldRebuildView,
        builder: (context, state) => switch (state) {
          MovementsInitial() || MovementsLoading() => const Center(
            child: CircularProgressIndicator(
              key: loadingKey,
              semanticsLabel: 'Cargando movimientos',
            ),
          ),
          // Fallo de escritura: la lista (confirmada) se conserva.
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
    );
  }
}

/// Qué mira el usuario: filtro de tipo y texto de búsqueda (Reto 2, S6).
typedef _ViewOptions = ({MovementFilter filter, String query});

_ViewOptions _viewOf(MovementsState state) => switch (state) {
  MovementsReady(:final filter, :final query) => (filter: filter, query: query),
  MovementsFailure(:final previous?) => (
    filter: previous.filter,
    query: previous.query,
  ),
  _ => (filter: MovementFilter.all, query: ''),
};

/// Contenido del estado listo: saldo, acciones y movimientos.
///
/// Sesión 6 (Paso 11): la pantalla es un `ListView.builder`. Solo se
/// construyen las filas visibles y cada movimiento lleva `ValueKey(id)`.
/// Las piezas de cabecera se crean una vez por resumen y se reutilizan: al
/// cambiar el filtro o la búsqueda la tarjeta de saldo no se reconstruye.
class _SummaryView extends StatelessWidget {
  const _SummaryView({required this.summary, required this.firebaseStatus});

  final WalletSummary summary;
  final FirebaseStatus firebaseStatus;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(20, 8, 20, 32);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bloc = context.read<MovementsBloc>();

    // Reto 2 de la Sesión 1: ocultar/mostrar solo cambia la presentación.
    return BlocBuilder<PrivacyCubit, PrivacyState>(
      builder: (context, privacy) {
        final header = <Widget>[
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
          // Sesión 6 (Paso 6): el saldo solo se reconstruye si cambia el
          // resumen; filtro, búsqueda o guardado no lo tocan.
          BlocSelector<MovementsBloc, MovementsState, WalletSummary?>(
            selector: WalletHomePage._summaryOf,
            builder: (context, selected) => BalanceCard(
              summary: selected ?? summary,
              hideBalance: privacy.hideBalance,
              onToggleVisibility: () => context.read<PrivacyCubit>().toggle(),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => WalletHomePage.openNewMovement(
                    context,
                    type: MovementType.income,
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Ingreso'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => WalletHomePage.openNewMovement(
                    context,
                    type: MovementType.expense,
                  ),
                  icon: const Icon(Icons.remove_rounded),
                  label: const Text('Egreso'),
                ),
              ),
            ],
          ),
          const SyncIndicator(),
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
        ];

        final footer = <Widget>[
          const SizedBox(height: 16),
          const WeatherCard(),
          const SizedBox(height: 12),
          ExchangeRateCard(
            balancePen: privacy.hideBalance ? null : summary.balance,
          ),
          const SizedBox(height: 16),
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
        ];

        // Sesión 6 (Paso 12): Ready vacío = mensaje + acción para crear.
        if (summary.isEmpty) {
          final items = [
            ...header,
            EmptyMovements(
              actionLabel: EmptyMovements.addLabel,
              onAction: () => WalletHomePage.openNewMovement(context),
            ),
            ...footer,
          ];
          return ListView.builder(
            padding: _padding,
            itemCount: items.length,
            itemBuilder: (_, index) => items[index],
          );
        }

        // Reto 2 (S6): solo los controles y las filas dependen del filtro.
        return BlocSelector<MovementsBloc, MovementsState, _ViewOptions>(
          selector: _viewOf,
          builder: (context, view) {
            final visible = MovementsReady(
              summary,
              filter: view.filter,
              query: view.query,
            ).visibleMovements;
            final controls = MovementSearchBar(
              key: const ValueKey('movement-search-bar'),
              filter: view.filter,
              query: view.query,
              onQueryChanged: (q) => bloc.add(MovementsSearchChanged(q)),
              onFilterChanged: (f) => bloc.add(MovementsFilterChanged(f)),
            );
            final noMatches = visible.isEmpty
                ? EmptyMovements(
                    message: view.query.trim().isEmpty
                        ? 'No hay movimientos de este tipo.'
                        : 'Ningún movimiento coincide con «${view.query.trim()}».',
                    actionLabel: EmptyMovements.clearLabel,
                    onAction: () {
                      bloc
                        ..add(const MovementsSearchChanged(''))
                        ..add(const MovementsFilterChanged(MovementFilter.all));
                    },
                  )
                : null;
            final fixedBefore = header.length + 1 + (noMatches == null ? 0 : 1);
            return ListView.builder(
              padding: _padding,
              itemCount: fixedBefore + visible.length + footer.length,
              itemBuilder: (context, index) {
                if (index < header.length) return header[index];
                if (index == header.length) return controls;
                if (noMatches != null && index == header.length + 1) {
                  return noMatches;
                }
                final row = index - fixedBefore;
                if (row >= visible.length) {
                  return footer[row - visible.length];
                }
                final movement = visible[row];
                // Paso 11: clave estable = id del movimiento, no el índice.
                return Padding(
                  key: ValueKey(movement.id),
                  padding: const EdgeInsets.only(bottom: 10),
                  child: MovementTile(
                    movement: movement,
                    hideAmount: privacy.hideBalance,
                    onDelete: () =>
                        WalletHomePage.confirmTrash(context, movement),
                    // Sesión 4: detalle por ruta nombrada con parámetro.
                    onTap: () => context.pushNamed(
                      AppRoutes.movementName,
                      pathParameters: {'id': movement.id},
                    ),
                    onEdit: () =>
                        WalletHomePage.editMovement(context, movement),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

/// Reto 1 (S6) y Reto 2 (S2): indicador de escritura. Pesimista: "Guardando…";
/// optimista: "Sincronizando…" mientras espera y "Cambio revertido" si el
/// repositorio rechazó la escritura.
class SyncIndicator extends StatelessWidget {
  const SyncIndicator({super.key});

  static const Key savingKey = Key('movements-saving');
  static const Key pendingKey = Key('movements-sync-pending');
  static const Key rolledBackKey = Key('movements-sync-rolled-back');
  static const String savingText = 'Guardando...';
  static const String pendingText = 'Sincronizando…';
  static const String rolledBackText = 'Cambio revertido: no se pudo guardar';

  static (bool, SyncStatus) _select(MovementsState state) => switch (state) {
    MovementsReady(:final isSaving, :final sync) => (isSaving, sync),
    MovementsFailure(:final previous?) => (false, previous.sync),
    _ => (false, SyncStatus.synced),
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return BlocSelector<MovementsBloc, MovementsState, (bool, SyncStatus)>(
      selector: _select,
      builder: (context, value) {
        final (isSaving, sync) = value;
        Widget? child;
        if (isSaving || sync == SyncStatus.pending) {
          child = Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LinearProgressIndicator(key: isSaving ? savingKey : pendingKey),
              const SizedBox(height: 4),
              Text(
                isSaving ? savingText : pendingText,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          );
        } else if (sync == SyncStatus.rolledBack) {
          child = Row(
            key: rolledBackKey,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.sync_problem_rounded, size: 16, color: scheme.error),
              const SizedBox(width: 6),
              Text(
                rolledBackText,
                style: TextStyle(fontSize: 12, color: scheme.error),
              ),
            ],
          );
        }
        return SizedBox(height: 32, child: child);
      },
    );
  }
}

/// Reto 2 (S6): buscador por título o categoría + ChoiceChip por tipo.
class MovementSearchBar extends StatefulWidget {
  const MovementSearchBar({
    super.key,
    required this.filter,
    required this.query,
    required this.onQueryChanged,
    required this.onFilterChanged,
  });

  final MovementFilter filter;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<MovementFilter> onFilterChanged;

  static const Key searchKey = Key('movements-search');
  static const Key filterKey = Key('movements-filter');
  static const String hint = 'Buscar por título o categoría';

  @override
  State<MovementSearchBar> createState() => _MovementSearchBarState();
}

class _MovementSearchBarState extends State<MovementSearchBar> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.query,
  );

  @override
  void didUpdateWidget(MovementSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Solo un cambio externo (p. ej. "Limpiar filtros") reescribe el campo;
    // lo que el usuario escribe ya está en el controlador.
    if (widget.query.trim() != _controller.text.trim()) {
      _controller.text = widget.query;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const labels = {
      MovementFilter.all: 'Todos',
      MovementFilter.income: 'Ingresos',
      MovementFilter.expense: 'Egresos',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: MovementSearchBar.searchKey,
          controller: _controller,
          onChanged: widget.onQueryChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: MovementSearchBar.hint,
            prefixIcon: const Icon(Icons.search_rounded),
            isDense: true,
            border: const OutlineInputBorder(),
            suffixIcon: widget.query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Borrar búsqueda',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _controller.clear();
                      widget.onQueryChanged('');
                    },
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          key: MovementSearchBar.filterKey,
          spacing: 8,
          children: [
            for (final MapEntry(key: filter, value: label) in labels.entries)
              ChoiceChip(
                label: Text(label),
                selected: widget.filter == filter,
                onSelected: (_) => widget.onFilterChanged(filter),
              ),
          ],
        ),
        const SizedBox(height: 8),
      ],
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

/// Sesión 6 (Paso 12): estado vacío con acción opcional.
class EmptyMovements extends StatelessWidget {
  const EmptyMovements({
    super.key,
    this.message = defaultMessage,
    this.actionLabel,
    this.onAction,
  });

  static const String defaultMessage = 'Todavía no registraste movimientos.';
  static const String addLabel = 'Registrar movimiento';
  static const String clearLabel = 'Limpiar filtros';

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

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
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
