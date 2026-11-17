import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/theme/seed_colors.dart';

/// Estado del tema de la aplicación.
///
/// Es inmutable: cada cambio produce una instancia nueva mediante
/// `copyWith`. `Equatable` compara por valor, así que dos estados con el mismo
/// `mode` y el mismo `seedColor` son iguales y BLoC omite emisiones
/// redundantes.
class ThemeState extends Equatable {
  const ThemeState({
    this.mode = ThemeMode.system,
    this.seedColor = SeedColors.granate,
  });

  final ThemeMode mode;

  /// Color semilla de Material 3 (Reto 4). Por defecto, el granate UNSAAC.
  final Color seedColor;

  bool get isDark => mode == ThemeMode.dark;

  ThemeState copyWith({ThemeMode? mode, Color? seedColor}) => ThemeState(
    mode: mode ?? this.mode,
    seedColor: seedColor ?? this.seedColor,
  );

  @override
  List<Object?> get props => [mode, seedColor];
}
