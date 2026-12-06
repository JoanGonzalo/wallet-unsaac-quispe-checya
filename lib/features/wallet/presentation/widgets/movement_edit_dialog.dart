import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Reto 1 (S2): formulario mínimo para corregir título y monto.
///
/// Devuelve el movimiento editado con `copyWith` (el `id` se conserva) o
/// `null` si el usuario cancela. No conoce el bloc: la pantalla decide qué
/// evento enviar.
class MovementEditDialog extends StatefulWidget {
  const MovementEditDialog({super.key, required this.movement});

  final Movement movement;

  static const Key titleFieldKey = Key('edit-title');
  static const Key amountFieldKey = Key('edit-amount');

  static Future<Movement?> show(BuildContext context, Movement movement) {
    return showDialog<Movement>(
      context: context,
      builder: (_) => MovementEditDialog(movement: movement),
    );
  }

  @override
  State<MovementEditDialog> createState() => _MovementEditDialogState();
}

class _MovementEditDialogState extends State<MovementEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.movement.title,
  );
  late final TextEditingController _amount = TextEditingController(
    text: widget.movement.amount.toStringAsFixed(2),
  );

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      widget.movement.copyWith(
        title: _title.text.trim(),
        amount: double.parse(_amount.text.replaceAll(',', '.')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar movimiento'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: MovementEditDialog.titleFieldKey,
              controller: _title,
              decoration: const InputDecoration(labelText: 'Título'),
              textInputAction: TextInputAction.next,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Escribe un título.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: MovementEditDialog.amountFieldKey,
              controller: _amount,
              decoration: const InputDecoration(
                labelText: 'Monto',
                prefixText: 'S/ ',
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                final amount = double.tryParse(
                  (value ?? '').replaceAll(',', '.'),
                );
                return (amount == null || amount <= 0)
                    ? 'El monto debe ser mayor que cero.'
                    : null;
              },
              onFieldSubmitted: (_) => _save(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }
}
