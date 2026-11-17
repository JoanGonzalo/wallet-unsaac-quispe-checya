import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';

/// Botón de la barra superior que recorre claro → oscuro → sistema (Reto 1).
///
/// El icono y el tooltip describen el modo **actual** y anuncian el siguiente,
/// de modo que el lector de pantalla informa qué ocurrirá al pulsar.
/// `BlocSelector` reconstruye solo este botón cuando cambia el modo.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key});

  static IconData iconFor(ThemeMode mode) => switch (mode) {
    ThemeMode.light => Icons.light_mode_outlined,
    ThemeMode.dark => Icons.dark_mode_outlined,
    ThemeMode.system => Icons.brightness_auto_outlined,
  };

  static String labelFor(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'claro',
    ThemeMode.dark => 'oscuro',
    ThemeMode.system => 'sistema',
  };

  static String tooltipFor(ThemeMode mode) =>
      'Tema: ${labelFor(mode)}. '
      'Cambiar a ${labelFor(ThemeCubit.nextMode(mode))}';

  @override
  Widget build(BuildContext context) {
    return BlocSelector<ThemeCubit, ThemeState, ThemeMode>(
      selector: (state) => state.mode,
      builder: (context, mode) {
        return IconButton(
          tooltip: tooltipFor(mode),
          icon: Icon(iconFor(mode)),
          onPressed: () => context.read<ThemeCubit>().toggle(),
        );
      },
    );
  }
}
