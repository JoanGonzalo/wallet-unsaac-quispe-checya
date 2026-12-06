import 'package:flutter/material.dart';
import 'package:wallet_unsaac/features/auth/presentation/validators/auth_validators.dart';

/// Reto 1 (S3): diálogo para pedir el enlace de restablecimiento.
///
/// Devuelve el correo validado, o `null` si el usuario cancela.
class PasswordResetDialog extends StatefulWidget {
  const PasswordResetDialog({super.key, this.initialEmail = ''});

  final String initialEmail;

  static const Key emailKey = Key('reset-email');
  static const String sendLabel = 'Enviar enlace';

  static Future<String?> show(BuildContext context, String initialEmail) {
    return showDialog<String>(
      context: context,
      builder: (_) => PasswordResetDialog(initialEmail: initialEmail),
    );
  }

  @override
  State<PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<PasswordResetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_email.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.lock_reset_rounded),
      title: const Text('Restablecer contraseña'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Escribe el correo de tu cuenta. Te enviaremos un enlace para '
              'crear una contraseña nueva.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: PasswordResetDialog.emailKey,
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'Correo',
                prefixIcon: Icon(Icons.alternate_email_rounded),
                border: OutlineInputBorder(),
              ),
              validator: AuthValidators.email,
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text(PasswordResetDialog.sendLabel),
        ),
      ],
    );
  }
}
