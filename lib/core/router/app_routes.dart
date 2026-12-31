/// Rutas de Wallet UNSAAC en un solo lugar (Sesión 4).
///
/// Cada ruta tiene un `path` y un `name`. Las pantallas navegan por nombre
/// (`goNamed`, `pushNamed`); los paths solo aparecen aquí y en el enrutador.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String dashboard = '/dashboard';
  static const String profile = '/profile';
  static const String movement = '/movement/:id';

  /// Reto 3 (S6): papelera (movimientos con `deletedAt`).
  static const String trash = '/trash';

  /// Reto 3 (S4): tercera rama del shell y su subruta con parámetro.
  static const String settings = '/settings';
  static const String settingsSection = ':section';

  static const String splashName = 'splash';
  static const String loginName = 'login';
  static const String registerName = 'register';
  static const String homeName = 'home';
  static const String dashboardName = 'dashboard';
  static const String profileName = 'profile';
  static const String movementName = 'movement';
  static const String trashName = 'trash';
  static const String settingsName = 'settings';
  static const String settingsSectionName = 'settings-section';

  /// Parámetro de consulta con la ruta privada pedida antes del login
  /// (Reto 1, S4: el enlace profundo se recupera tras autenticarse).
  static const String fromParam = 'from';

  /// Rutas a las que se entra sin sesión.
  static const Set<String> public = {login, register};

  /// Ruta de un movimiento concreto.
  static String movementPath(String id) => '/movement/$id';
}
