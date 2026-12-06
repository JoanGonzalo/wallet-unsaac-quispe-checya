import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';

/// Página para rutas inexistentes (`errorBuilder`).
///
/// Explica el problema y ofrece salidas. No muestra trazas internas: el
/// detalle técnico solo se imprime en modo depuración.
class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({super.key, this.error});

  final Exception? error;

  static const String title = 'Página no encontrada';
  static const String homeLabel = 'Ir al inicio';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    assert(() {
      debugPrint('RouteErrorPage: $error');
      return true;
    }());
    return Scaffold(
      appBar: AppBar(title: const Text('Wallet UNSAAC')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.explore_off_rounded, size: 72, color: scheme.error),
              const SizedBox(height: 16),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'La dirección que abriste no existe o ya no está disponible.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => context.goNamed(AppRoutes.homeName),
                icon: const Icon(Icons.home_rounded),
                label: const Text(homeLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
