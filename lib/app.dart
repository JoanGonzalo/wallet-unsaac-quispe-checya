import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/app_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/seed_colors.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/widgets/auth_message_listener.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/exchange/data/repositories/http_exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_rate_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/session_data_listener.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/data/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';

/// Raíz de la aplicación.
///
/// Aquí se inyectan las dependencias que el resto del árbol necesita. El
/// orden es obligatorio:
/// 1. `MultiRepositoryProvider` crea el repositorio (solo repositorios).
/// 2. `MultiBlocProvider` crea `ThemeCubit`, `PrivacyCubit` y
///    `MovementsBloc`; este último lee el repositorio con `context.read`.
/// 3. `BlocBuilder<ThemeCubit, ThemeState>` reconstruye `MaterialApp`.
///
/// `BlocBuilder` escucha el `ThemeCubit` y reconstruye `MaterialApp` cuando
/// cambia el modo claro/oscuro. Es el primer flujo evento → estado → interfaz
/// del curso.
class WalletApp extends StatelessWidget {
  const WalletApp({
    super.key,
    required this.firebaseStatus,
    this.themePreferences,
    this.initialThemeMode = ThemeMode.system,
    this.initialSeedColor = SeedColors.granate,
    this.repository,
    this.authRepository,
    this.weatherRepository,
    this.weatherCache,
    this.exchangeRateRepository,
    this.initialLocation = AppRoutes.splash,
    this.optimisticUpdates = true,
  });

  /// Reto 1 (S6): alta, edición y papelera optimistas con rollback. Las
  /// pruebas del taller lo apagan para observar el flujo pesimista.
  final bool optimisticUpdates;

  /// Sesión 4: ruta inicial del enrutador (las pruebas pueden cambiarla).
  final String initialLocation;

  final FirebaseStatus firebaseStatus;

  /// Fuente de datos inyectable. Si es `null` se usa la implementación en
  /// memoria del taller. Permite pruebas y demos con repositorios falsos.
  final WalletRepository? repository;

  /// Sesión 3: autenticación inyectable. Si es `null` se elige Firebase
  /// cuando está listo y el modo local en otro caso.
  final AuthRepository? authRepository;

  /// Sesión 7: servicio REST de clima inyectable para pruebas.
  final WeatherRepository? weatherRepository;

  /// Reto 2 (S7): caché del último clima válido (en memoria o SharedPreferences).
  final WeatherCache? weatherCache;

  /// Reto 1 (S7): segunda fuente REST (tipo de cambio USD → PEN).
  final ExchangeRateRepository? exchangeRateRepository;

  /// Almacenamiento del tema (Reto 1). `null` en pruebas: no se persiste.
  final ThemePreferences? themePreferences;

  /// Modo leído en `main` antes de `runApp`.
  final ThemeMode initialThemeMode;

  /// Color semilla leído en `main` antes de `runApp` (Reto 4).
  final Color initialSeedColor;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<WalletRepository>(
          // Sesión 5: Firestore si Firebase está listo (proyecto real o
          // emulador); memoria en modo local. La presentación solo ve el
          // contrato.
          create: (_) =>
              repository ??
              (firebaseStatus.isReady
                  ? FirestoreWalletRepository()
                  : InMemoryWalletRepository()),
        ),
        RepositoryProvider<AuthRepository>(
          create: (_) =>
              authRepository ??
              (firebaseStatus.isReady
                  ? FirebaseAuthRepository()
                  : InMemoryAuthRepository()),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          // Sesión 3: la sesión se observa desde el arranque.
          BlocProvider<AuthBloc>(
            lazy: false,
            create: (context) =>
                AuthBloc(repository: context.read<AuthRepository>())
                  ..add(const AuthStarted()),
          ),
          BlocProvider(
            create: (_) => ThemeCubit(
              preferences: themePreferences,
              initialMode: initialThemeMode,
              initialSeedColor: initialSeedColor,
            ),
          ),
          // Reto 2: estado de presentación, vive mientras la app está abierta.
          BlocProvider(create: (_) => PrivacyCubit()),
          // Sesión 2: el bloc recibe el contrato del repositorio, nunca la
          // implementación. `lazy: false` lo crea de inmediato y
          // `MovementsStarted` inicia la carga en el primer frame.
          // Sesión 5: la carga la dispara `SessionDataListener` cuando hay un
          // usuario autenticado (los datos son de cada uid).
          BlocProvider(
            lazy: false,
            create: (context) => MovementsBloc(
              repository: context.read<WalletRepository>(),
              optimistic: optimisticUpdates,
            ),
          ),
          // Sesión 7: servicio externo de clima desacoplado de Firestore.
          BlocProvider<WeatherBloc>(
            create: (_) => WeatherBloc(
              repository: weatherRepository ?? OpenMeteoWeatherRepository(),
              cache: weatherCache ?? InMemoryWeatherCache(),
            ),
          ),
          // Reto 1 (S7): segunda fuente REST independiente (USD → PEN).
          BlocProvider<ExchangeRateBloc>(
            create: (_) => ExchangeRateBloc(
              repository:
                  exchangeRateRepository ?? HttpExchangeRateRepository(),
            ),
          ),
        ],
        child: _RouterView(
          firebaseStatus: firebaseStatus,
          initialLocation: initialLocation,
        ),
      ),
    );
  }
}

/// Sesión 4: dueña del enrutador.
///
/// El [AppRouter] se crea en `initState` (debajo de los providers, para leer
/// `AuthBloc`) y no en `build`: así cambiar el tema no crea un enrutador
/// nuevo ni pierde la pila de navegación ni el estado de las pestañas.
class _RouterView extends StatefulWidget {
  const _RouterView({
    required this.firebaseStatus,
    required this.initialLocation,
  });

  final FirebaseStatus firebaseStatus;
  final String initialLocation;

  @override
  State<_RouterView> createState() => _RouterViewState();
}

class _RouterViewState extends State<_RouterView> {
  late final AppRouter _appRouter = AppRouter(
    authBloc: context.read<AuthBloc>(),
    firebaseStatus: widget.firebaseStatus,
    initialLocation: widget.initialLocation,
  );

  @override
  void dispose() {
    _appRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, themeState) {
        return MaterialApp.router(
          title: 'Wallet UNSAAC',
          debugShowCheckedModeBanner: false,
          // Reto 4: la semilla del estado alimenta ambos temas.
          theme: AppTheme.light(themeState.seedColor),
          darkTheme: AppTheme.dark(themeState.seedColor),
          themeMode: themeState.mode,
          routerConfig: _appRouter.router,
          // Los mensajes de sesión se muestran sobre cualquier ruta.
          builder: (context, child) => AuthMessageListener(
            child: SessionDataListener(child: child ?? const SizedBox.shrink()),
          ),
        );
      },
    );
  }
}
