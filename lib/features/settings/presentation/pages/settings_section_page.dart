import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/theme/seed_colors.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/features/settings/domain/settings_section.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/firebase_status_card.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/seed_color_picker.dart';

/// Reto 3 (S4): `/settings/:section`.
///
/// Lee el parámetro de ruta y lo valida con [SettingsSection.tryParse]. Un
/// valor desconocido no rompe la app: muestra un aviso con salida a la
/// lista de ajustes.
class SettingsSectionPage extends StatelessWidget {
  const SettingsSectionPage({
    super.key,
    required this.section,
    required this.firebaseStatus,
  });

  /// Valor crudo del parámetro `:section`.
  final String section;
  final FirebaseStatus firebaseStatus;

  static const Key invalidKey = Key('settings-invalid-section');
  static const String invalidTitle = 'Sección no válida';

  @override
  Widget build(BuildContext context) {
    final parsed = SettingsSection.tryParse(section);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.goNamed(AppRoutes.settingsName),
        ),
        title: Text(parsed?.title ?? invalidTitle),
      ),
      body: switch (parsed) {
        null => _InvalidSection(value: section),
        SettingsSection.tema => const _ThemeSection(),
        SettingsSection.privacidad => const _PrivacySection(),
        SettingsSection.acerca => _AboutSection(status: firebaseStatus),
      },
    );
  }
}

class _ThemeSection extends StatelessWidget {
  const _ThemeSection();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ThemeCubit>().state;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Modo', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(
              value: ThemeMode.light,
              label: Text('Claro'),
              icon: Icon(Icons.light_mode_outlined),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              label: Text('Oscuro'),
              icon: Icon(Icons.dark_mode_outlined),
            ),
            ButtonSegment(
              value: ThemeMode.system,
              label: Text('Sistema'),
              icon: Icon(Icons.brightness_auto_outlined),
            ),
          ],
          selected: {state.mode},
          onSelectionChanged: (modes) =>
              context.read<ThemeCubit>().setMode(modes.first),
        ),
        const SizedBox(height: 28),
        Text('Color', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final option in SeedColors.options)
              SeedSwatch(
                option: option,
                selected: option.color.toARGB32() == state.seedColor.toARGB32(),
                onTap: () =>
                    context.read<ThemeCubit>().setSeedColor(option.color),
              ),
          ],
        ),
      ],
    );
  }
}

class _PrivacySection extends StatelessWidget {
  const _PrivacySection();

  @override
  Widget build(BuildContext context) {
    final hide = context.select<PrivacyCubit, bool>(
      (cubit) => cubit.state.hideBalance,
    );
    return ListView(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.visibility_off_outlined),
          title: const Text('Ocultar importes'),
          subtitle: const Text('El saldo y los montos se muestran con puntos.'),
          value: hide,
          onChanged: (_) => context.read<PrivacyCubit>().toggle(),
        ),
      ],
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection({required this.status});

  final FirebaseStatus status;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const ListTile(
          leading: Icon(Icons.account_balance_wallet_rounded),
          title: Text('Wallet UNSAAC'),
          subtitle: Text('Versión 1.0.0 · Desarrollo de Software II'),
        ),
        const SizedBox(height: 12),
        FirebaseStatusCard(status: status),
      ],
    );
  }
}

class _InvalidSection extends StatelessWidget {
  const _InvalidSection({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    return Center(
      key: SettingsSectionPage.invalidKey,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.rule_rounded, size: 64),
            const SizedBox(height: 12),
            Text(
              SettingsSectionPage.invalidTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              '«$value» no es una sección de ajustes. Opciones: '
              '${SettingsSection.values.map((s) => s.name).join(', ')}.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => context.goNamed(AppRoutes.settingsName),
              child: const Text('Ver ajustes'),
            ),
          ],
        ),
      ),
    );
  }
}
