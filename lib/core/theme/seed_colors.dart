import 'package:flutter/material.dart';

/// Opción de color semilla que se ofrece al usuario (Reto 4).
class SeedOption {
  const SeedOption(this.name, this.color);

  final String name;
  final Color color;
}

/// Catálogo de colores semilla.
///
/// Solo se define **una** semilla por opción: `ColorScheme.fromSeed` deriva
/// primary, surface, onPrimary, etc. para claro y oscuro con contraste
/// accesible, así que no se codifica ningún otro color a mano.
abstract final class SeedColors {
  /// Granate institucional UNSAAC: valor por defecto.
  static const Color granate = Color(0xFF7A1F2B);

  static const List<SeedOption> options = [
    SeedOption('Granate UNSAAC', granate),
    SeedOption('Azul andino', Color(0xFF1E5AA8)),
    SeedOption('Verde Sacsayhuamán', Color(0xFF2E7D32)),
    SeedOption('Dorado inca', Color(0xFFC28E0E)),
    SeedOption('Morado cantuta', Color(0xFF6A1B9A)),
  ];

  /// Devuelve la opción cuyo color coincide con [argb], o `null`.
  static SeedOption? byArgb(int argb) {
    for (final option in options) {
      if (option.color.toARGB32() == argb) return option;
    }
    return null;
  }
}
