import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/masked_amount.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Fila de un movimiento financiero.
///
/// Recibe [hideAmount] y los callbacks desde la pantalla; no conoce ningún
/// bloc. La pantalla decide qué evento enviar cuando el usuario actúa.
class MovementTile extends StatelessWidget {
  const MovementTile({
    super.key,
    required this.movement,
    this.hideAmount = false,
    this.onDelete,
    this.onEdit,
    this.onTap,
  });

  final Movement movement;
  final bool hideAmount;

  /// Sesión 2: intención de eliminar este movimiento.
  final VoidCallback? onDelete;

  /// Reto 1 (S2): intención de editar este movimiento.
  final VoidCallback? onEdit;

  /// Sesión 4: abre el detalle del movimiento.
  final VoidCallback? onTap;

  static String editTooltip(Movement movement) => 'Editar ${movement.title}';

  static String deleteTooltip(Movement movement) =>
      'Eliminar ${movement.title}';

  static const Color _incomeLight = Color(0xFF2E7D32);
  static const Color _incomeDark = Color(0xFF81C784);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = movement.isIncome
        ? (isDark ? _incomeDark : _incomeLight)
        : scheme.error;

    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.only(
          left: 16,
          right: 4,
          top: 6,
          bottom: 6,
        ),
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.12),
          child: Icon(
            movement.isIncome
                ? Icons.south_west_rounded
                : Icons.north_east_rounded,
            color: accent,
            size: 20,
          ),
        ),
        title: Text(
          movement.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${movement.category} · ${formatShortDate(movement.date)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              label: hideAmount ? kMaskedAmountSemantics : null,
              excludeSemantics: hideAmount,
              child: Text(
                hideAmount
                    ? kMaskedAmount
                    : '${movement.isIncome ? '+' : '-'} '
                          '${MoneyFormat.soles(movement.amount)}',
                style: TextStyle(color: accent, fontWeight: FontWeight.w600),
              ),
            ),
            if (onEdit != null)
              IconButton(
                tooltip: editTooltip(movement),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: onEdit,
              ),
            if (onDelete != null)
              IconButton(
                tooltip: deleteTooltip(movement),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}
