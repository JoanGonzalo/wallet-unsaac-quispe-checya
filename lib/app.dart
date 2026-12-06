import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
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
import 'package:wallet_unsaac/features/auth/presentation/pages/auth_gate.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';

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
  });

  final FirebaseStatus firebaseStatus;

  /// Fuente de datos inyectable. Si es `null` se usa la implementación en
  /// memoria del taller. Permite pruebas y demos con repositorios falsos.
  final WalletRepository? repository;

  /// Sesión 3: autenticación inyectable. Si es `null` se elige Firebase
  /// cuando está listo y el modo local en otro caso.
  final AuthRepository? authRepository;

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
          create: (_) => repository ?? InMemoryWalletRepository(),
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
          BlocProvider(
            lazy: false,
            create: (context) =>
                MovementsBloc(repository: context.read<WalletRepository>())
                  ..add(const MovementsStarted()),
          ),
        ],
        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, themeState) {
            return MaterialApp(
              title: 'Wallet UNSAAC',
              debugShowCheckedModeBanner: false,
              // Reto 4: la semilla del estado alimenta ambos temas.
              theme: AppTheme.light(themeState.seedColor),
              darkTheme: AppTheme.dark(themeState.seedColor),
              themeMode: themeState.mode,
              home: AuthGate(firebaseStatus: firebaseStatus),
            );
          },
        ),
      ),
    );
  }
}
