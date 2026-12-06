import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/display_name_dialog.dart';

/// Perfil: identidad de la sesión y cierre (Sesión 4).
///
/// Lee [AuthBloc] y envía eventos; no navega a mano: al cerrar sesión, el
/// guardián del enrutador lleva al login.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  static const Key logoutKey = Key('profile-logout');
  static const Key uidKey = Key('profile-uid');
  static const String logoutLabel = 'Cerrar sesión';
  static const String editNameLabel = 'Editar nombre';

  Future<void> _confirmLogout(BuildContext context) async {
    final bloc = context.read<AuthBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Tendrás que volver a ingresar con tu correo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(logoutLabel),
          ),
        ],
      ),
    );
    if (confirmed ?? false) bloc.add(const AuthLogoutRequested());
  }

  Future<void> _editName(BuildContext context, String current) async {
    final bloc = context.read<AuthBloc>();
    final name = await DisplayNameDialog.show(context, current);
    if (name != null) bloc.add(AuthDisplayNameChanged(name));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AuthBloc>().state;
    final scheme = Theme.of(context).colorScheme;
    final user = state is AuthAuthenticated ? state.user : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimaryContainer,
                    child: Text(
                      user.initial,
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  user.label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  user.email,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerHighest,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.badge_outlined),
                        title: const Text('Nombre para mostrar'),
                        subtitle: Text(user.displayName ?? 'Sin nombre'),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: () => _editName(context, user.displayName ?? ''),
                      ),
                      ListTile(
                        leading: const Icon(Icons.fingerprint_rounded),
                        title: const Text('Identificador (uid)'),
                        subtitle: Text(user.uid, key: uidKey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  key: logoutKey,
                  onPressed: () => _confirmLogout(context),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(logoutLabel),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: scheme.error,
                  ),
                ),
              ],
            ),
    );
  }
}
