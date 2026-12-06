import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Sesión 5 (Paso 11): `StreamBuilder` sobre `watchSummary()`.
///
/// Indicador pequeño de sincronización: espera, datos o error. El dueño del
/// estado de la pantalla sigue siendo `MovementsBloc`; este widget muestra
/// que el stream del repositorio emite en vivo (en Firestore, también los
/// cambios hechos desde otro dispositivo).
class LiveSyncBadge extends StatefulWidget {
  const LiveSyncBadge({super.key});

  static const Key badgeKey = Key('live-sync-badge');

  @override
  State<LiveSyncBadge> createState() => _LiveSyncBadgeState();
}

class _LiveSyncBadgeState extends State<LiveSyncBadge> {
  // El stream se crea una vez: crearlo en build reiniciaría la suscripción
  // en cada reconstrucción.
  late final Stream<WalletSummary> _stream = context
      .read<WalletRepository>()
      .watchSummary();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return StreamBuilder<WalletSummary>(
      stream: _stream,
      builder: (context, snapshot) {
        final (IconData icon, String text, Color color) = switch (snapshot) {
          AsyncSnapshot(hasError: true) => (
            Icons.cloud_off_rounded,
            'Sin sincronización',
            scheme.error,
          ),
          AsyncSnapshot(:final data?) => (
            Icons.cloud_done_rounded,
            'En vivo · ${data.movements.length} movimientos',
            scheme.primary,
          ),
          _ => (
            Icons.cloud_sync_rounded,
            'Conectando…',
            scheme.onSurfaceVariant,
          ),
        };
        return Row(
          key: LiveSyncBadge.badgeKey,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(text, style: TextStyle(fontSize: 12, color: color)),
          ],
        );
      },
    );
  }
}
