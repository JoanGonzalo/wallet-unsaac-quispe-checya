import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

/// Reto 3 (S6): papelera.
///
/// Se reconstruye desde el repositorio (`watchTrash()`: documentos con
/// `deletedAt`), no desde memoria de la pantalla: si se cierra la app o se
/// entra desde otro dispositivo, la papelera sigue ahí. Restaurar envía
/// `MovementRestored` (el id se conserva); el borrado definitivo pide una
/// confirmación que advierte que no se puede deshacer.
class TrashPage extends StatefulWidget {
  const TrashPage({super.key});

  static const String title = 'Papelera';
  static const String emptyMessage = 'La papelera está vacía.';
  static const String errorMessage = 'No se pudo cargar la papelera.';
  static const String restoredMessage = 'Movimiento restaurado.';
  static const String deleteForeverLabel = 'Eliminar definitivamente';

  static String restoreTooltip(Movement m) => 'Restaurar ${m.title}';
  static String deleteTooltip(Movement m) =>
      'Eliminar definitivamente ${m.title}';

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  // Se crea una vez: en build se reiniciaría la suscripción.
  late final Stream<List<Movement>> _trash = context
      .read<WalletRepository>()
      .watchTrash();

  void _restore(Movement movement) {
    context.read<MovementsBloc>().add(MovementRestored(movement.id));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(TrashPage.restoredMessage)));
  }

  Future<void> _deleteForever(Movement movement) async {
    final bloc = context.read<MovementsBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_forever_rounded),
        title: const Text('¿Eliminar definitivamente?'),
        content: Text(
          '«${movement.title}» se borrará para siempre. '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(TrashPage.deleteForeverLabel),
          ),
        ],
      ),
    );
    if (confirmed == true) bloc.add(MovementRemoved(movement.id));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.goNamed(AppRoutes.homeName),
        ),
        title: const Text(TrashPage.title),
      ),
      body: StreamBuilder<List<Movement>>(
        stream: _trash,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _Message(
              icon: Icons.cloud_off_rounded,
              text: TrashPage.errorMessage,
            );
          }
          final items = snapshot.data;
          if (items == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return const _Message(
              icon: Icons.delete_outline_rounded,
              text: TrashPage.emptyMessage,
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Los movimientos de la papelera no cuentan en el saldo.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                );
              }
              final movement = items[index - 1];
              return Card(
                key: ValueKey(movement.id),
                child: ListTile(
                  title: Text(
                    movement.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${movement.isIncome ? '+' : '-'} '
                    '${MoneyFormat.soles(movement.amount)} · '
                    'eliminado el ${formatShortDate(movement.deletedAt!)}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: TrashPage.restoreTooltip(movement),
                        icon: const Icon(Icons.restore_rounded),
                        onPressed: () => _restore(movement),
                      ),
                      IconButton(
                        tooltip: TrashPage.deleteTooltip(movement),
                        icon: Icon(
                          Icons.delete_forever_rounded,
                          color: scheme.error,
                        ),
                        onPressed: () => _deleteForever(movement),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: scheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
