import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

/// Sesión 5: los datos son de cada usuario (`users/{uid}/...`).
///
/// Cuando aparece un usuario autenticado distinto del anterior (arranque con
/// sesión restaurada, acceso, cambio de cuenta) se recargan los movimientos.
/// Un cambio de nombre (mismo uid) no recarga.
class SessionDataListener extends StatelessWidget {
  const SessionDataListener({super.key, required this.child});

  final Widget child;

  static String? _uidOf(AuthState state) =>
      state is AuthAuthenticated ? state.user.uid : null;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current is AuthAuthenticated && _uidOf(previous) != _uidOf(current),
      listener: (context, _) =>
          context.read<MovementsBloc>().add(const MovementsStarted()),
      child: child,
    );
  }
}
