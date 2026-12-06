import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/features/settings/domain/settings_section.dart';

/// Reto 3 (S4): raíz de la rama de ajustes.
///
/// Abre cada sección con `goNamed` y el parámetro `section`: la subruta
/// queda dentro de la rama, así la pestaña conserva su pila.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        children: [
          for (final section in SettingsSection.values)
            ListTile(
              key: ValueKey('settings-${section.name}'),
              leading: Icon(section.icon),
              title: Text(section.title),
              subtitle: Text(section.description),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.goNamed(
                AppRoutes.settingsSectionName,
                pathParameters: {'section': section.name},
              ),
            ),
        ],
      ),
    );
  }
}
