import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';

/// `Cubit` que gobierna el tema de la aplicación.
///
/// Un Cubit es un BLoC sin eventos explícitos: la interfaz invoca métodos y el
/// Cubit emite estados. El modo inicial lo recibe ya leído desde `main`
/// (antes de `runApp`); el Cubit solo se encarga de **escribir** cada cambio
/// en [ThemePreferences] (Reto 1).
class ThemeCubit extends Cubit<ThemeState> {
  ThemeCubit({this.preferences, ThemeMode initialMode = ThemeMode.system})
    : super(ThemeState(mode: initialMode));

  /// Almacenamiento inyectado. Puede ser `null` en pruebas o demos donde no
  /// interesa persistir.
  final ThemePreferences? preferences;

  /// Orden del ciclo del botón de tema: claro → oscuro → sistema → claro.
  static ThemeMode nextMode(ThemeMode current) => switch (current) {
    ThemeMode.light => ThemeMode.dark,
    ThemeMode.dark => ThemeMode.system,
    ThemeMode.system => ThemeMode.light,
  };

  /// Avanza al siguiente modo del ciclo y lo guarda.
  Future<void> toggle() => setMode(nextMode(state.mode));

  /// Emite el modo solicitado y lo persiste de inmediato.
  ///
  /// Primero se emite (la interfaz responde sin esperar al disco) y después se
  /// guarda con `await`, para que quien llame pueda esperar la escritura.
  Future<void> setMode(ThemeMode mode) async {
    emit(state.copyWith(mode: mode));
    await preferences?.saveMode(mode);
  }

  Future<void> useSystemMode() => setMode(ThemeMode.system);
}
