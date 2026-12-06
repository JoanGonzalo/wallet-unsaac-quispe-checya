import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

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
final _new = Movement(
  id: 'tx-002',
  title: 'Pasaje',
  category: 'Transporte',
  amount: 20,
  type: MovementType.expense,
  date: DateTime(2026, 11, 2),
);

/// Repositorio cuya escritura queda pendiente hasta que la prueba la libera.
class _SlowAddRepository extends InMemoryWalletRepository {
  _SlowAddRepository() : super(latency: Duration.zero, movements: _seed);
  final gate = Completer<void>();

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    await gate.future;
    return super.addMovement(movement);
  }
}

/// Reto 2 (S2) — Guardado visible con copyWith.
void main() {
  test('copyWith conserva el resumen y cambia isSaving', () {
    final ready = MovementsReady(WalletSummary(movements: _seed));
    expect(ready.copyWith(isSaving: true).summary, ready.summary);
    expect(ready.copyWith(isSaving: true), isNot(ready));
    expect(ready.copyWith(), ready);
  });

  blocTest<MovementsBloc, MovementsState>(
    'el alta emite [Ready(isSaving: true), Ready(isSaving: false)]',
    build: () => MovementsBloc(
      repository: InMemoryWalletRepository(
        latency: Duration.zero,
        movements: _seed,
      ),
    ),
    seed: () => MovementsReady(WalletSummary(movements: _seed)),
    act: (bloc) => bloc.add(MovementAdded(_new)),
    expect: () => [
      MovementsReady(WalletSummary(movements: _seed), isSaving: true),
      MovementsReady(WalletSummary(movements: [..._seed, _new])),
    ],
  );

  blocTest<MovementsBloc, MovementsState>(
    'si el alta falla, tras el guardado se emite MovementsFailure',
    build: () => MovementsBloc(repository: const FailingWalletRepository()),
    seed: () => MovementsReady(WalletSummary(movements: _seed)),
    act: (bloc) => bloc.add(MovementAdded(_new)),
    expect: () => [
      MovementsReady(WalletSummary(movements: _seed), isSaving: true),
      // Reto 3: el fallo conserva el último estado listo para la pantalla.
      MovementsFailure(
        MovementsBloc.addFailureMessage,
        previous: MovementsReady(WalletSummary(movements: _seed)),
      ),
    ],
  );

  testWidgets('la lista sigue visible y aparece «Guardando...»', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _SlowAddRepository();
    await tester.pumpWidget(
      WalletApp(
        authRepository: signedInAuth(),
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: repository,
        // Flujo pesimista del taller (S2 reto 2 / S6): la lista espera la
        // confirmación y muestra «Guardando...».
        optimisticUpdates: false,
      ),
    );
    await tester.pumpAndSettle();

    await addViaForm(tester, title: 'Ingreso de demostración');
    await settleSheet(tester);
    expect(find.text('Guardando...'), findsOneWidget);
    expect(find.text('Beca'), findsOneWidget); // la lista no desaparece

    repository.gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Guardando...'), findsNothing);
    expect(find.text('Ingreso de demostración'), findsOneWidget);
  });
}
