import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_edit_dialog.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

import 'support/fake_auth_repository.dart';

/// Repositorio que no aplica la actualización: sirve para demostrar que la
/// prueba del bloc falla si el repositorio no actualiza.
class _IgnoringUpdateRepository extends InMemoryWalletRepository {
  _IgnoringUpdateRepository({super.movements}) : super(latency: Duration.zero);

  @override
  Future<WalletSummary> updateMovement(Movement movement) => loadSummary();
}

final _a = Movement(
  id: 'tx-001',
  title: 'Beca',
  category: 'Beca',
  amount: 500,
  type: MovementType.income,
  date: DateTime(2026, 11, 1),
);
final _b = Movement(
  id: 'tx-002',
  title: 'Pasaje',
  category: 'Transporte',
  amount: 20,
  type: MovementType.expense,
  date: DateTime(2026, 11, 2),
);
final _c = Movement(
  id: 'tx-003',
  title: 'Almuerzo',
  category: 'Alimentación',
  amount: 8,
  type: MovementType.expense,
  date: DateTime(2026, 11, 3),
);

WalletRepository _repo() =>
    InMemoryWalletRepository(latency: Duration.zero, movements: [_a, _b, _c]);

/// Reto 1 (S2) — Edición de un movimiento.
void main() {
  group('Movement.copyWith', () {
    test('cambia los campos pedidos y conserva el id', () {
      final edited = _b.copyWith(title: 'Pasaje corregido', amount: 35);
      expect(edited.id, _b.id);
      expect(edited.title, 'Pasaje corregido');
      expect(edited.amount, 35);
      expect(edited.category, _b.category);
      expect(edited.date, _b.date);
    });
  });

  group('MovementUpdated', () {
    late WalletSummary edited;
    setUp(() {
      edited = WalletSummary(movements: [_a, _b.copyWith(amount: 35), _c]);
    });

    blocTest<MovementsBloc, MovementsState>(
      'reemplaza el movimiento en su posición y recalcula el saldo',
      build: () => MovementsBloc(repository: _repo()),
      act: (bloc) => bloc.add(MovementUpdated(_b.copyWith(amount: 35))),
      expect: () => [MovementsReady(edited)],
      verify: (bloc) {
        final summary = (bloc.state as MovementsReady).summary;
        expect(summary.movements.map((m) => m.id), [
          'tx-001',
          'tx-002',
          'tx-003',
        ]);
        expect(summary.movements, hasLength(3)); // no se duplica
        expect(summary.balance, 500 - 35 - 8);
      },
    );

    test('la expectativa falla si el repositorio no actualiza', () async {
      final bloc = MovementsBloc(
        repository: _IgnoringUpdateRepository(movements: [_a, _b, _c]),
      )..add(MovementUpdated(_b.copyWith(amount: 35)));
      await expectLater(bloc.stream, emits(isNot(MovementsReady(edited))));
      await bloc.close();
    });

    blocTest<MovementsBloc, MovementsState>(
      'un id inexistente no agrega ni duplica movimientos',
      build: () => MovementsBloc(repository: _repo()),
      seed: () => MovementsReady(WalletSummary(movements: [_a, _b, _c])),
      act: (bloc) => bloc.add(
        MovementUpdated(
          Movement(
            id: 'tx-999',
            title: 'Fantasma',
            category: 'X',
            amount: 1,
            type: MovementType.income,
            date: DateTime(2026, 11, 9),
          ),
        ),
      ),
      // Solo el indicador de guardado y su cierre: el resumen no cambia.
      expect: () => [
        MovementsReady(WalletSummary(movements: [_a, _b, _c]), isSaving: true),
        MovementsReady(WalletSummary(movements: [_a, _b, _c])),
      ],
    );
  });

  testWidgets('el formulario de edición corrige el monto en la pantalla', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      WalletApp(
        authRepository: signedInAuth(),
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: _repo(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('S/ 472.00'), findsOneWidget);

    await tester.tap(find.byTooltip(MovementTile.editTooltip(_b)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(MovementEditDialog.amountFieldKey), '35');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('- S/ 35.00'), findsOneWidget);
    expect(find.text('S/ 457.00'), findsOneWidget);
  });
}
