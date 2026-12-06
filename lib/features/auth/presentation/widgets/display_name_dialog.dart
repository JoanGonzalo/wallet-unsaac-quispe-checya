import 'package:flutter/material.dart';

/// Reto 2 (S3): diálogo para editar el nombre para mostrar.
///
/// Devuelve el texto escrito (puede ser vacío: borra el nombre) o `null` si
/// el usuario cancela.
class DisplayNameDialog extends StatefulWidget {
  const DisplayNameDialog({super.key, this.initialName = ''});

  final String initialName;

  static const Key fieldKey = Key('display-name-field');
  static const String saveLabel = 'Guardar';
  static const int maxLength = 40;

  static Future<String?> show(BuildContext context, String initialName) {
    return showDialog<String>(
      context: context,
      builder: (_) => DisplayNameDialog(initialName: initialName),
    );
  }

  @override
  State<DisplayNameDialog> createState() => _DisplayNameDialogState();
}

class _DisplayNameDialogState extends State<DisplayNameDialog> {
  late final _name = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_name.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nombre para mostrar'),
      content: TextField(
        key: DisplayNameDialog.fieldKey,
        controller: _name,
        autofocus: true,
        maxLength: DisplayNameDialog.maxLength,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Nombre',
          helperText: 'Déjalo vacío para mostrar tu correo.',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text(DisplayNameDialog.saveLabel),
        ),
      ],
    );
  }
}
