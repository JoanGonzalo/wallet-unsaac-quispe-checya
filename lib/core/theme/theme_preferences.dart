import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/core/theme/seed_colors.dart';

/// Contrato de almacenamiento de las preferencias de tema (Reto 1).
///
/// Separar el almacenamiento en una interfaz permite:
/// - probar el `ThemeCubit` con una implementación falsa o con
///   `SharedPreferences.setMockInitialValues`;
/// - cambiar la tecnología de persistencia sin tocar el Cubit ni la interfaz.
///
/// La lectura es síncrona porque se hace una sola vez en `main`, antes de
/// `runApp`, sobre una instancia de `SharedPreferences` ya cargada.
abstract interface class ThemePreferences {
  /// Devuelve el último modo guardado o [ThemeMode.system] si no hay valor
  /// o el valor guardado no es válido. Nunca lanza excepciones.
  ThemeMode loadMode();

  /// Guarda el modo elegido por el usuario.
  Future<void> saveMode(ThemeMode mode);

  /// Reto 4: devuelve el color semilla guardado o el granate por defecto si
  /// no hay valor o no pertenece al catálogo. Nunca lanza excepciones.
  Color loadSeedColor();

  /// Reto 4: guarda el color semilla elegido.
  Future<void> saveSeedColor(Color color);
}

/// Implementación con `shared_preferences`.
///
/// El modo se guarda como texto (`light`, `dark`, `system`) y no como índice:
/// si Flutter reordena el enum, los valores guardados siguen siendo válidos.
class SharedPreferencesThemePreferences implements ThemePreferences {
  SharedPreferencesThemePreferences(this._prefs);

  static const String modeKey = 'theme_mode';
  static const String seedKey = 'theme_seed_color';

  final SharedPreferences _prefs;

  @override
  ThemeMode loadMode() {
    try {
      final raw = _prefs.getString(modeKey);
      return ThemeMode.values.firstWhere(
        (mode) => mode.name == raw,
        orElse: () => ThemeMode.system,
      );
    } catch (_) {
      // Valor corrupto (por ejemplo, otro tipo guardado con la misma clave):
      // se arranca siguiendo al sistema en lugar de romper el inicio.
      return ThemeMode.system;
    }
  }

  @override
  Future<void> saveMode(ThemeMode mode) async {
    await _prefs.setString(modeKey, mode.name);
  }

  @override
  Color loadSeedColor() {
    try {
      final raw = _prefs.getInt(seedKey);
      if (raw == null) return SeedColors.granate;
      return SeedColors.byArgb(raw)?.color ?? SeedColors.granate;
    } catch (_) {
      return SeedColors.granate;
    }
  }

  @override
  Future<void> saveSeedColor(Color color) async {
    await _prefs.setInt(seedKey, color.toARGB32());
  }
}
