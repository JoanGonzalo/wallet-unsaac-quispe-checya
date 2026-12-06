import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/flaky_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import 'support/failing_wallet_repository.dart';
import 'support/fake_auth_repository.dart';
import 'support/form_helpers.dart';

final _seed = [
  Movement(
    id: 'tx-001',
    title: 'Beca',
    category: 'Beca',
    amount: 500,
    type: MovementType.income,
    date: DateTime(2026, 11, 1),
  ),
];

/// Falla solo las escrituras: la carga funciona y la primera alta falla.
FlakyWalletRepository _writeFails() => FlakyWalletRepository(
  InMemoryWalletRepository(latency: Duration.zero, movements: _seed),
  failures: 0,
  writeFailures: 1,
  failureDelay: Duration.zero,
);

/// Reto 3 (S2) — Error visible y reintento.
void main() {
  blocTest<MovementsBloc, MovementsState>(
    'un fallo de baja conserva el último estado listo',
    build: () => MovementsBloc(repository: const FailingWalletRepository()),
    seed: () => MovementsReady(WalletSummary(movements: _seed)),
    act: (bloc) => bloc.add(const MovementRemoved('tx-001')),
    expect: () => [
      MovementsFailure(
        MovementsBloc.removeFailureMessage,
        previous: MovementsReady(WalletSummary(movements: _seed)),
      ),
    ],
  );

  testWidgets('un fallo de alta muestra el SnackBar y mantiene la lista', (
    tester,
  ) async {
    // S4: la barra de navegación inferior ocupa espacio; vista alta.
    tester.view.physicalSize = const Size(900, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      WalletApp(
        authRepository: signedInAuth(),
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: _writeFails(),
      ),
    );
    await tester.pumpAndSettle();

    await addViaForm(tester);
    await tester.pump(); // procesa el evento
    await tester.pump(); // emite el fallo
    await tester.pump(const Duration(milliseconds: 750)); // animación

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text(MovementsBloc.addFailureMessage), findsOneWidget);
    expect(find.text('Beca'), findsOneWidget); // la lista no se pierde
    expect(find.text('Saldo disponible'), findsOneWidget);
  });

  testWidgets('«Reintentar» envía MovementsStarted y recarga', (tester) async {
    await tester.pumpWidget(
      WalletApp(
        authRepository: signedInAuth(),
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: _writeFails(),
      ),
    );
    await tester.pumpAndSettle();
    final bloc = BlocProvider.of<MovementsBloc>(
      tester.element(find.byType(WalletHomePage)),
    );
    final states = <MovementsState>[];
    final sub = bloc.stream.listen(states.add);
    addTearDown(sub.cancel);

    await addViaForm(tester);
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(SnackBarAction),
        matching: find.text(WalletHomePage.retryLabel),
      ),
    );
    await tester.pumpAndSettle();

    expect(states.whereType<MovementsFailure>(), hasLength(1));
    expect(states, contains(const MovementsLoading()));
    expect(bloc.state, MovementsReady(WalletSummary(movements: _seed)));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('el fallo de la carga inicial muestra la vista de error', (
    tester,
  ) async {
    await tester.pumpWidget(
      WalletApp(
        authRepository: signedInAuth(),
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: const FailingWalletRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(MovementsBloc.loadFailureMessage), findsWidgets);
    expect(find.text('Saldo disponible'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Reintentar'), findsOneWidget);
  });

  testWidgets('el SnackBar se cierra solo a los 4 segundos', (tester) async {
    await tester.pumpWidget(
      WalletApp(
        authRepository: signedInAuth(),
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: _writeFails(),
      ),
    );
    await tester.pumpAndSettle();
    await addViaForm(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });
}
