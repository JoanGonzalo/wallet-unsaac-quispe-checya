import 'dart:async';

import 'package:flutter/foundation.dart';

/// Convierte un `Stream` (el de `AuthBloc`) en el `Listenable` que espera
/// `GoRouter.refreshListenable`.
///
/// Notifica en cada emisión para que el enrutador vuelva a evaluar
/// `redirect`. Cancela la suscripción en [dispose]: sin eso, el listener
/// seguiría vivo después de cerrar la app.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
