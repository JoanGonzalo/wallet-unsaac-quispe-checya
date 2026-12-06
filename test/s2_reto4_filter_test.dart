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
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';

import 'support/fake_auth_repository.dart';

final _income = Movement(
  id: 'tx-001',
  title: 'Beca',
  category: 'Beca',
  amount: 500,
  type: MovementType.income,
  date: DateTime(2026, 11, 1),
);
final _expense = Movement(
  id: 'tx-002',
  title: 'Pasaje',
  category: 'Transporte',
  amount: 20,
  type: MovementType.expense,
  date: DateTime(2026, 11, 2),
);
final _summary = WalletSummary(movements: [_income, _expense]);

MovementsBloc _bloc() => MovementsBloc(
  repository: InMemoryWalletRepository(
    latency: Duration.zero,
    movements: [_income, _expense],
  ),
);

/// Reto 4 (S2) — Filtro por tipo con BlocSelector.
void main() {
  group('MovementsFilterChanged', () {
    blocTest<MovementsBloc, MovementsState>(
      'filtro de ingresos: solo ingresos visibles, saldo intacto',
      build: _bloc,
      seed: () => MovementsReady(_summary),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.income)),
      expect: () => [MovementsReady(_summary, filter: MovementFilter.income)],
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.visibleMovements, [_income]);
        expect(state.summary, _summary);
        expect(state.summary.balance, 480);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'filtro de egresos: solo egresos visibles, saldo intacto',
      build: _bloc,
      seed: () => MovementsReady(_summary),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.expense)),
      expect: () => [MovementsReady(_summary, filter: MovementFilter.expense)],
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.visibleMovements, [_expense]);
        expect(state.summary.balance, 480);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'filtro «todos»: vuelve a mostrar todo',
      build: _bloc,
      seed: () => MovementsReady(_summary, filter: MovementFilter.expense),
      act: (bloc) => bloc.add(const MovementsFilterChanged(MovementFilter.all)),
      expect: () => [MovementsReady(_summary)],
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.visibleMovements, [_income, _expense]);
        expect(state.summary.balance, 480);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'el filtro se conserva al agregar un movimiento',
      build: _bloc,
      seed: () => MovementsReady(_summary, filter: MovementFilter.expense),
      act: (bloc) => bloc.add(MovementAdded(_expense.copyWith())),
      skip: 1, // indicador de guardado
      expect: () => [
        MovementsReady(
          WalletSummary(movements: [_income, _expense, _expense]),
          filter: MovementFilter.expense,
        ),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'sin datos el evento se ignora',
      build: _bloc,
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.income)),
      expect: () => <MovementsState>[],
    );
  });

  testWidgets('filtrar no reconstruye la tarjeta de saldo', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      WalletApp(
        authRepository: signedInAuth(),
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: InMemoryWalletRepository(
          latency: Duration.zero,
          movements: [_income, _expense],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final cardBefore = tester.widget<BalanceCard>(find.byType(BalanceCard));

    await tester.tap(
      find.descendant(
        // Reto 2 (S6): el filtro por tipo pasó a ChoiceChip.
        of: find.byType(ChoiceChip),
        matching: find.text('Egresos'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pasaje'), findsOneWidget);
    expect(find.text('Beca'), findsNothing);
    expect(find.text('S/ 480.00'), findsOneWidget);
    // Misma instancia: el padre no se reconstruyó al cambiar el filtro.
    expect(
      identical(
        tester.widget<BalanceCard>(find.byType(BalanceCard)),
        cardBefore,
      ),
      isTrue,
    );
  });
}
