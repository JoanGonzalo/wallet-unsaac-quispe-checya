import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

/// Firebase Local Emulator Suite (solo desarrollo y evidencias).
///
/// Se activa con `--dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2` (la IP del
/// equipo vista desde el emulador de Android). Usa un proyecto `demo-*`: el
/// emulador lo acepta sin credenciales reales y nunca se conecta a la nube,
/// así se puede probar Auth y Firestore sin subir claves al repositorio.
abstract final class FirebaseEmulator {
  static const String host = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
  static const int authPort = 9099;
  static const int firestorePort = 8080;

  static bool get enabled => host.isNotEmpty;

  static const String projectId = 'demo-wallet-unsaac';

  /// Opciones ficticias: el prefijo `demo-` indica al SDK y a los emuladores
  /// que no existe un proyecto real detrás.
  static const FirebaseOptions options = FirebaseOptions(
    apiKey: 'demo-api-key',
    appId: '1:000000000000:android:0000000000000000',
    messagingSenderId: '000000000000',
    projectId: projectId,
  );
}
