import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/validators/auth_validators.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/auth_form_field.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/auth_scaffold.dart';

/// Pantalla de registro.
///
/// Valida la confirmación, envía [AuthRegisterRequested] y se cierra cuando el
/// bloc emite [AuthAuthenticated]; el guardián de GoRouter abre la billetera.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  static const Key emailKey = Key('register-email');
  static const Key passwordKey = Key('register-password');
  static const Key confirmKey = Key('register-confirm');
  static const Key submitKey = Key('register-submit');
  static const String submitLabel = 'Crear cuenta';

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
      AuthRegisterRequested(
        email: _email.text.trim(),
        password: _password.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AuthBloc, bool>(
      (bloc) => bloc.state is AuthLoading,
    );

    // Sesión 4: no se cierra a mano al autenticarse; el guardián del
    // enrutador reemplaza el registro por la billetera.
    return PopScope(
      canPop: true,
      child: AuthScaffold(
        showBack: true,
        onBack: () => context.canPop()
            ? context.pop()
            : context.goNamed(AppRoutes.loginName),
        title: 'Crea tu cuenta',
        subtitle: 'Registra tu correo para guardar tus movimientos.',
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthFormField(
                key: RegisterPage.emailKey,
                controller: _email,
                label: 'Correo',
                icon: Icons.alternate_email_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: AuthValidators.email,
                enabled: !isLoading,
              ),
              const SizedBox(height: 14),
              AuthFormField(
                key: RegisterPage.passwordKey,
                controller: _password,
                label: 'Contraseña',
                icon: Icons.lock_outline_rounded,
                obscure: true,
                validator: AuthValidators.newPassword,
                enabled: !isLoading,
              ),
              const SizedBox(height: 14),
              AuthFormField(
                key: RegisterPage.confirmKey,
                controller: _confirm,
                label: 'Confirmar contraseña',
                icon: Icons.lock_reset_rounded,
                obscure: true,
                textInputAction: TextInputAction.done,
                validator: (value) =>
                    AuthValidators.confirmation(value, _password.text),
                onSubmitted: (_) => _submit(),
                enabled: !isLoading,
              ),
              const SizedBox(height: 20),
              FilledButton(
                key: RegisterPage.submitKey,
                onPressed: isLoading ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: isLoading
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : const Text(RegisterPage.submitLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
