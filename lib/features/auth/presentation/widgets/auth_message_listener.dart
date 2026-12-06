import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';

/// Muestra los mensajes de autenticación en un SnackBar (S3, movido a la
/// raíz en S4).
///
/// El guardián del enrutador decide la pantalla; este listener solo informa.
/// Una expiración (Reto 3 S3 / Reto 2 S4) ofrece «Volver a iniciar sesión».
class AuthMessageListener extends StatelessWidget {
  const AuthMessageListener({super.key, required this.child});

  final Widget child;

  static const String reloginLabel = 'Volver a iniciar sesión';

  static String? _messageOf(AuthState state) => switch (state) {
    AuthAuthenticated(:final message) => message,
    AuthUnauthenticated(:final message) => message,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) {
        final message = _messageOf(current);
        return message != null && message != _messageOf(previous);
      },
      listener: (context, state) {
        final message = _messageOf(state);
        if (message == null) return;
        final expired = state is AuthUnauthenticated && state.sessionExpired;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(message),
              persist: false,
              duration: Duration(seconds: expired ? 8 : 4),
              action: expired
                  ? SnackBarAction(
                      label: reloginLabel,
                      onPressed: () => LoginPage.focusPasswordOf(context),
                    )
                  : null,
            ),
          );
      },
      child: child,
    );
  }
}
