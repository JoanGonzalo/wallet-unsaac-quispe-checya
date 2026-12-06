import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:wallet_unsaac/core/config/firebase_emulator.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/firebase_options.dart';

/// Inicialización defensiva de Firebase.
///
/// La aplicación debe poder abrirse incluso antes de que el estudiante haya
/// creado su proyecto de Firebase. Por eso se distinguen tres situaciones:
/// - credenciales ausentes  → modo local, sin excepción;
/// - credenciales presentes → inicialización normal;
/// - fallo de inicialización → estado de error visible, sin bloquear la UI.
abstract final class FirebaseBootstrap {
  /// `true` cuando `firebase_options.dart` ya fue generado por FlutterFire.
  static bool get isConfigured {
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      return options.apiKey.isNotEmpty &&
          !options.apiKey.startsWith('REEMPLAZAR');
    } catch (_) {
      return false;
    }
  }

  static Future<FirebaseStatus> initialize() async {
    if (FirebaseEmulator.enabled) {
      return _initializeEmulator();
    }
    if (!isConfigured) {
      return const FirebaseStatus.notConfigured();
    }

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      return const FirebaseStatus.ready();
    } on FirebaseException catch (error) {
      return FirebaseStatus.failed('${error.code}: ${error.message}');
    } catch (error) {
      return FirebaseStatus.failed(error.toString());
    }
  }

  /// Conecta Auth (y desde la Sesión 5, Firestore) al Emulator Suite local.
  static Future<FirebaseStatus> _initializeEmulator() async {
    try {
      await Firebase.initializeApp(options: FirebaseEmulator.options);
      await FirebaseAuth.instance.useAuthEmulator(
        FirebaseEmulator.host,
        FirebaseEmulator.authPort,
      );
      // Sesión 5: Firestore también apunta al emulador local.
      FirebaseFirestore.instance.useFirestoreEmulator(
        FirebaseEmulator.host,
        FirebaseEmulator.firestorePort,
      );
      return const FirebaseStatus.emulator();
    } catch (error) {
      return FirebaseStatus.failed(error.toString());
    }
  }
}
