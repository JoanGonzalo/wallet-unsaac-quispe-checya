import 'package:flutter/material.dart';

/// Reto 3 (S4): secciones válidas de `/settings/:section`.
///
/// El parámetro de ruta llega como texto libre; [tryParse] lo valida contra
/// esta lista cerrada.
enum SettingsSection {
  tema('Tema y color', Icons.palette_outlined, 'Modo claro u oscuro y color.'),
  privacidad(
    'Privacidad',
    Icons.visibility_off_outlined,
    'Ocultar importes en pantalla.',
  ),
  acerca('Acerca de', Icons.info_outline_rounded, 'Versión y conexión.');

  const SettingsSection(this.title, this.icon, this.description);

  final String title;
  final IconData icon;
  final String description;

  /// Devuelve la sección cuyo nombre coincide con [value], o `null`.
  static SettingsSection? tryParse(String value) {
    final normalized = value.trim().toLowerCase();
    for (final section in values) {
      if (section.name == normalized) return section;
    }
    return null;
  }
}
