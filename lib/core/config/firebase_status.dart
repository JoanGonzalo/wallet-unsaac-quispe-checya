/// Estado de la inicialización de Firebase.
///
/// Se modela como un valor inmutable para que la interfaz pueda explicar con
/// precisión qué ocurrió, sin lanzar excepciones durante el arranque.
enum FirebaseState { ready, emulator, notConfigured, failed }

class FirebaseStatus {
  const FirebaseStatus._(this.state, [this.detail]);

  const FirebaseStatus.ready() : this._(FirebaseState.ready);

  /// Conectado al Firebase Local Emulator Suite (proyecto `demo-*`).
  const FirebaseStatus.emulator() : this._(FirebaseState.emulator);

  const FirebaseStatus.notConfigured() : this._(FirebaseState.notConfigured);

  const FirebaseStatus.failed(String detail)
    : this._(FirebaseState.failed, detail);

  final FirebaseState state;
  final String? detail;

  bool get isReady =>
      state == FirebaseState.ready || state == FirebaseState.emulator;

  String get label => switch (state) {
    FirebaseState.ready => 'conectado',
    FirebaseState.emulator => 'emulador local (demo-wallet-unsaac)',
    FirebaseState.notConfigured => 'no configurado (modo local)',
    FirebaseState.failed => 'error de inicialización',
  };

  String get hint => switch (state) {
    FirebaseState.ready =>
      'firebase_core se inicializó correctamente antes de runApp.',
    FirebaseState.emulator =>
      'Auth y Firestore apuntan al Firebase Local Emulator Suite; '
          'no se usan credenciales reales.',
    FirebaseState.notConfigured =>
      'Ejecuta flutterfire configure y vuelve a compilar. '
          'Mientras tanto, la app usa datos de demostración.',
    FirebaseState.failed =>
      detail ?? 'Revisa la consola de Flutter para conocer el detalle.',
  };
}
