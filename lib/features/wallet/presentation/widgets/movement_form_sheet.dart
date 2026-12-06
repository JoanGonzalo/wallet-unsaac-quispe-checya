import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Sesión 6: formulario único de alta y edición.
///
/// Devuelve un [Movement] al guardar o `null` si el usuario cancela. No
/// conoce el bloc: la pantalla decide si envía `MovementAdded` (sin
/// [movement]) o `MovementUpdated` (con [movement]; el `id` se conserva).
/// La hoja no se cierra mientras haya un campo inválido.
class MovementFormSheet extends StatefulWidget {
  const MovementFormSheet({
    super.key,
    this.movement,
    this.initialType = MovementType.expense,
    this.clock = DateTime.now,
  });

  /// Movimiento a editar; `null` para un alta.
  final Movement? movement;

  /// Tipo preseleccionado en un alta.
  final MovementType initialType;

  /// Reloj inyectable: fecha por defecto e identificador del alta.
  final DateTime Function() clock;

  static const Key titleKey = Key('form-title');
  static const Key categoryKey = Key('form-category');
  static const Key amountKey = Key('form-amount');
  static const Key typeKey = Key('form-type');
  static const Key dateKey = Key('form-date');
  static const Key saveKey = Key('form-save');

  static const String newTitle = 'Nuevo movimiento';
  static const String editTitle = 'Editar movimiento';
  static const String saveLabel = 'Guardar';
  static const String titleError = 'Escribe un título.';
  static const String amountError = 'El monto debe ser mayor que cero.';
  static const String amountFormatError = 'Escribe un monto válido.';
  static const String defaultCategory = 'General';

  /// Abre la hoja modal. `isScrollControlled` y los `viewInsets` mantienen
  /// el formulario visible encima del teclado.
  static Future<Movement?> show(
    BuildContext context, {
    Movement? movement,
    MovementType initialType = MovementType.expense,
  }) {
    return showModalBottomSheet<Movement>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          MovementFormSheet(movement: movement, initialType: initialType),
    );
  }

  /// Validación pura (también la usan las pruebas).
  static String? validateTitle(String? value) =>
      (value == null || value.trim().isEmpty) ? titleError : null;

  static String? validateAmount(String? value) {
    final text = (value ?? '').trim().replaceAll(',', '.');
    final amount = double.tryParse(text);
    if (amount == null) return amountFormatError;
    if (amount <= 0) return amountError;
    return null;
  }

  @override
  State<MovementFormSheet> createState() => _MovementFormSheetState();
}

class _MovementFormSheetState extends State<MovementFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final Movement? _original = widget.movement;
  late final TextEditingController _title = TextEditingController(
    text: _original?.title ?? '',
  );
  late final TextEditingController _category = TextEditingController(
    text: _original?.category ?? '',
  );
  late final TextEditingController _amount = TextEditingController(
    text: _original?.amount.toStringAsFixed(2) ?? '',
  );
  late MovementType _type = _original?.type ?? widget.initialType;
  late DateTime _date = _original?.date ?? _today();

  bool get _isEditing => _original != null;

  DateTime _today() {
    final now = widget.clock();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _title.dispose();
    _category.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Fecha del movimiento',
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final category = _category.text.trim();
    final amount = double.parse(_amount.text.trim().replaceAll(',', '.'));
    final values = Movement(
      id: _original?.id ?? 'tx-${widget.clock().microsecondsSinceEpoch}',
      title: _title.text.trim(),
      category: category.isEmpty ? MovementFormSheet.defaultCategory : category,
      amount: amount,
      type: _type,
      date: _date,
      deletedAt: _original?.deletedAt,
    );
    Navigator.of(context).pop(values);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final insets = MediaQuery.viewInsetsOf(context);

    return Padding(
      padding: EdgeInsets.only(bottom: insets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing
                    ? MovementFormSheet.editTitle
                    : MovementFormSheet.newTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<MovementType>(
                key: MovementFormSheet.typeKey,
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: MovementType.income,
                    label: Text('Ingreso'),
                    icon: Icon(Icons.south_west_rounded),
                  ),
                  ButtonSegment(
                    value: MovementType.expense,
                    label: Text('Egreso'),
                    icon: Icon(Icons.north_east_rounded),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) =>
                    setState(() => _type = selection.first),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: MovementFormSheet.titleKey,
                controller: _title,
                autofocus: !_isEditing,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Título',
                  hintText: 'Ej.: Pasaje al campus',
                  border: OutlineInputBorder(),
                ),
                validator: MovementFormSheet.validateTitle,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: MovementFormSheet.categoryKey,
                controller: _category,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Categoría (opcional)',
                  hintText: MovementFormSheet.defaultCategory,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: MovementFormSheet.amountKey,
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  prefixText: 'S/ ',
                  border: OutlineInputBorder(),
                ),
                validator: MovementFormSheet.validateAmount,
                onFieldSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: MovementFormSheet.dateKey,
                onPressed: _pickDate,
                icon: const Icon(Icons.event_outlined),
                label: Text('Fecha: ${formatShortDate(_date)}'),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: MovementFormSheet.saveKey,
                      onPressed: _save,
                      child: const Text(MovementFormSheet.saveLabel),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
