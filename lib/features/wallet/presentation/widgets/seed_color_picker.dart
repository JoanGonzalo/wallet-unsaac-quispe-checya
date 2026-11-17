import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/theme/seed_colors.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';

/// Botón de la barra superior que abre el selector de color (Reto 4).
class SeedColorButton extends StatelessWidget {
  const SeedColorButton({super.key});

  static const String tooltip = 'Cambiar color del tema';

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      icon: const Icon(Icons.palette_outlined),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => const SeedColorSheet(),
      ),
    );
  }
}

/// Hoja inferior con las opciones de color semilla.
///
/// La hoja en sí no escucha al Cubit: cada muestra usa un `BlocSelector`
/// que solo se reconstruye cuando cambia **su** condición de «seleccionada».
class SeedColorSheet extends StatelessWidget {
  const SeedColorSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Color del tema',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Se aplica a toda la app en modo claro y oscuro.',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final option in SeedColors.options)
                  BlocSelector<ThemeCubit, ThemeState, bool>(
                    selector: (state) => state.seedColor == option.color,
                    builder: (context, selected) => SeedSwatch(
                      option: option,
                      selected: selected,
                      onTap: () =>
                          context.read<ThemeCubit>().setSeedColor(option.color),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Muestra circular de un color semilla.
///
/// El color activo se indica con un borde, un icono de verificación y el
/// flag `selected` de Semantics para lectores de pantalla.
class SeedSwatch extends StatelessWidget {
  const SeedSwatch({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final SeedOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Contraste del icono calculado a partir de la luminancia de la semilla.
    final onSeed =
        ThemeData.estimateBrightnessForColor(option.color) == Brightness.dark
        ? Colors.white
        : Colors.black;

    return Semantics(
      button: true,
      selected: selected,
      label: option.name,
      excludeSemantics: true,
      child: Tooltip(
        message: option.name,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? scheme.onSurface : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: option.color,
                    shape: BoxShape.circle,
                  ),
                  child: selected
                      ? Icon(Icons.check_rounded, color: onSeed)
                      : null,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: 72,
                child: Text(
                  option.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
