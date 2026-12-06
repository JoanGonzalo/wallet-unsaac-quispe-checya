import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/validators/auth_validators.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/password_reset_dialog.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/auth_form_field.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/auth_scaffold.dart';

/// Pantalla de acceso.
///
/// Valida, envía [AuthLoginRequested] y escucha [AuthLoading] para deshabilitar
/// el botón. No llama al repositorio ni conoce Firebase.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.showDemoHint = false, this.initialEmail});

  /// En modo local muestra la cuenta de demostración.
  final bool showDemoHint;

  /// Reto 3 (S3): correo de la sesión que expiró.
  final String? initialEmail;

  /// Reto 3 (S3): lleva el foco a la contraseña del login montado.
  static void focusPasswordOf(BuildContext context) {
    _LoginPageState._active?._passwordFocus.requestFocus();
  }

  static const Key emailKey = Key('login-email');
  static const Key passwordKey = Key('login-password');
  static const Key submitKey = Key('login-submit');
  static const String submitLabel = 'Ingresar';
  static const String registerLabel = 'Crear una cuenta';
  static const String forgotLabel = '¿Olvidaste tu contraseña?';

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  /// Login visible en este momento (solo hay uno: lo monta el gate).
  static _LoginPageState? _active;

  @override
  void initState() {
    super.initState();
    _active = this;
    // Sesión 4: con GoRouter el login se crea por ruta; el correo de una
    // sesión expirada se toma del estado del bloc.
    if (widget.initialEmail == null) {
      final state = context.read<AuthBloc>().state;
      if (state is AuthUnauthenticated && state.lastEmail != null) {
        _email.text = state.lastEmail!;
      }
    }
  }

  @override
  void didUpdateWidget(LoginPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final email = widget.initialEmail;
    if (email != null && email != oldWidget.initialEmail) _email.text = email;
  }

  @override
  void dispose() {
    if (_active == this) _active = null;
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
      AuthLoginRequested(email: _email.text.trim(), password: _password.text),
    );
  }

  /// Sesión 4: el registro se apila con `pushNamed`; al autenticarse, el
  /// guardián lo reemplaza por la billetera.
  void _openRegister() => context.pushNamed(AppRoutes.registerName);

  /// Reto 1 (S3): pide el correo (precargado con lo escrito) y envía el
  /// evento. El mensaje de resultado lo muestra el gate.
  Future<void> _openPasswordReset() async {
    final email = await PasswordResetDialog.show(context, _email.text.trim());
    if (email == null || !mounted) return;
    context.read<AuthBloc>().add(AuthPasswordResetRequested(email));
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AuthBloc, bool>(
      (bloc) => bloc.state is AuthLoading,
    );

    return AuthScaffold(
      title: 'Inicia sesión',
      subtitle: 'Accede a tu billetera universitaria.',
      footer: Column(
        children: [
          TextButton(
            onPressed: isLoading ? null : _openRegister,
            child: const Text('¿No tienes cuenta? ${LoginPage.registerLabel}'),
          ),
          if (widget.showDemoHint) const _DemoHint(),
        ],
      ),
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthFormField(
                key: LoginPage.emailKey,
                controller: _email,
                label: 'Correo',
                icon: Icons.alternate_email_rounded,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: AuthValidators.email,
                enabled: !isLoading,
              ),
              const SizedBox(height: 14),
              AuthFormField(
                key: LoginPage.passwordKey,
                controller: _password,
                label: 'Contraseña',
                icon: Icons.lock_outline_rounded,
                obscure: true,
                focusNode: _passwordFocus,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                validator: AuthValidators.loginPassword,
                onSubmitted: (_) => _submit(),
                enabled: !isLoading,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: isLoading ? null : _openPasswordReset,
                  child: const Text(LoginPage.forgotLabel),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                key: LoginPage.submitKey,
                onPressed: isLoading ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: isLoading
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : const Text(LoginPage.submitLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoHint extends StatelessWidget {
  const _DemoHint();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: scheme.onSecondaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Modo local (sin Firebase). Cuenta de demostración:\n'
                '${InMemoryAuthRepository.demoEmail} · '
                '${InMemoryAuthRepository.demoPassword}',
                style: TextStyle(color: scheme.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
