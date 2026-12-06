import 'package:flutter/material.dart';

/// Espera mientras `AuthBloc` resuelve la sesión persistida (Sesión 4).
///
/// No navega ni consulta Firebase: el guardián la reemplaza cuando la sesión
/// queda resuelta.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  static const Key splashKey = Key('auth-splash');

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      key: splashKey,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.account_balance_wallet_rounded, size: 56),
            SizedBox(height: 20),
            CircularProgressIndicator(semanticsLabel: 'Recuperando sesión'),
          ],
        ),
      ),
    );
  }
}
