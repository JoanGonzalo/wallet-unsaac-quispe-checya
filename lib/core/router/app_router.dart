import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/router/go_router_refresh_stream.dart';
import 'package:wallet_unsaac/core/router/route_error_page.dart';
import 'package:wallet_unsaac/core/router/shell_scaffold.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/login_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/profile_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/register_page.dart';
import 'package:wallet_unsaac/features/auth/presentation/pages/splash_page.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/settings/presentation/pages/settings_page.dart';
import 'package:wallet_unsaac/features/settings/presentation/pages/settings_section_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_detail_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/trash_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

/// Tabla de rutas y guardián de sesión (Sesión 4).
///
/// Se crea una sola vez (en el `State` de la raíz) y se libera con
/// [dispose]. `refreshListenable` vuelve a evaluar [_redirect] en cada
/// estado nuevo del [AuthBloc].
class AppRouter {
  AppRouter({
    required AuthBloc authBloc,
    required this._firebaseStatus,
    String initialLocation = AppRoutes.splash,
  }) : _authBloc = authBloc,
       _refresh = GoRouterRefreshStream(authBloc.stream) {
    router = GoRouter(
      initialLocation: initialLocation,
      debugLogDiagnostics: kDebugMode,
      refreshListenable: _refresh,
      redirect: _redirect,
      errorBuilder: (context, state) => RouteErrorPage(error: state.error),
      routes: _routes(),
    );
  }

  final AuthBloc _authBloc;
  final FirebaseStatus _firebaseStatus;
  final GoRouterRefreshStream _refresh;
  late final GoRouter router;

  List<RouteBase> _routes() => [
    GoRoute(
      path: AppRoutes.splash,
      name: AppRoutes.splashName,
      builder: (_, _) => const SplashPage(),
    ),
    GoRoute(
      path: AppRoutes.login,
      name: AppRoutes.loginName,
      builder: (_, _) => LoginPage(showDemoHint: !_firebaseStatus.isReady),
    ),
    GoRoute(
      path: AppRoutes.register,
      name: AppRoutes.registerName,
      builder: (_, _) => const RegisterPage(),
    ),
    // Fuera del shell: el detalle ocupa toda la pantalla y se apila.
    GoRoute(
      path: AppRoutes.movement,
      name: AppRoutes.movementName,
      builder: (_, state) =>
          MovementDetailPage(movementId: state.pathParameters['id']!),
    ),
    // Reto 3 (S6): la papelera también se apila sobre el shell.
    GoRoute(
      path: AppRoutes.trash,
      name: AppRoutes.trashName,
      builder: (_, _) => const TrashPage(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => ShellScaffold(navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              name: AppRoutes.homeName,
              builder: (_, _) =>
                  WalletHomePage(firebaseStatus: _firebaseStatus),
            ),
          ],
        ),
        // Sesión 8: rama Panel con indicadores y gráficas.
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.dashboard,
              name: AppRoutes.dashboardName,
              builder: (_, _) => const DashboardPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.profile,
              name: AppRoutes.profileName,
              builder: (_, _) => const ProfilePage(),
            ),
          ],
        ),
        // Reto 3 (S4): tercera rama con subruta parametrizada.
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.settings,
              name: AppRoutes.settingsName,
              builder: (_, _) => SettingsPage(firebaseStatus: _firebaseStatus),
              routes: [
                GoRoute(
                  path: AppRoutes.settingsSection,
                  name: AppRoutes.settingsSectionName,
                  builder: (_, state) => SettingsSectionPage(
                    section: state.pathParameters['section']!,
                    firebaseStatus: _firebaseStatus,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ];

  /// Guardián de sesión. Se lee como una matriz estado × ruta:
  ///
  /// | Estado              | Ruta pública / splash | Ruta privada          |
  /// |---------------------|-----------------------|-----------------------|
  /// | `AuthInitial`       | → `/splash`           | → `/splash?from=...`  |
  /// | `AuthLoading`       | se conserva           | se conserva           |
  /// | `AuthAuthenticated` | → `from` o `/home`    | permitido             |
  /// | `AuthUnauthenticated` | splash → `/login`   | → `/login?from=...`   |
  ///
  /// Nunca redirige a la misma ruta (devuelve `null`), así no hay bucles. El
  /// guardián solo decide: los mensajes los muestra la raíz de la app.
  String? _redirect(BuildContext context, GoRouterState state) {
    final location = state.matchedLocation;
    final isSplash = location == AppRoutes.splash;
    final isPublic = AppRoutes.public.contains(location);
    final from = state.uri.queryParameters[AppRoutes.fromParam];

    switch (_authBloc.state) {
      case AuthInitial():
        if (isSplash) return null;
        return _withFrom(AppRoutes.splash, isPublic ? null : state.uri);
      case AuthLoading():
        return null;
      case AuthAuthenticated():
        if (isSplash || isPublic) return _safeFrom(from) ?? AppRoutes.home;
        return null;
      case AuthUnauthenticated(:final message):
        if (isPublic) return null;
        if (isSplash) return _withFrom(AppRoutes.login, _parse(from));
        // Tras un cierre voluntario no se recuerda la ubicación: la próxima
        // cuenta que entre no debe heredar la pantalla de la anterior.
        if (message == AuthMessages.signedOut) return AppRoutes.login;
        return _withFrom(AppRoutes.login, state.uri);
    }
  }

  /// Agrega `?from=` con la ruta privada pedida (solo rutas internas).
  ///
  /// En un arranque en frío Android entrega la URI completa del enlace
  /// (`wallet://unsaac/movement/tx-001`): se conserva solo path y consulta.
  static String _withFrom(String target, Uri? from) {
    final path = from == null ? null : _internal(from);
    if (path == null || path.isEmpty || path == AppRoutes.home) return target;
    return Uri(
      path: target,
      queryParameters: {AppRoutes.fromParam: path},
    ).toString();
  }

  static String _internal(Uri uri) =>
      uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;

  static Uri? _parse(String? from) => from == null ? null : Uri.tryParse(from);

  /// Solo acepta rutas relativas internas: evita redirecciones abiertas.
  static String? _safeFrom(String? from) {
    if (from == null || !from.startsWith('/') || from.startsWith('//')) {
      return null;
    }
    final path = Uri.tryParse(from)?.path ?? '';
    if (path == AppRoutes.splash || AppRoutes.public.contains(path)) {
      return null;
    }
    return from;
  }

  void dispose() {
    router.dispose();
    _refresh.dispose();
  }
}
