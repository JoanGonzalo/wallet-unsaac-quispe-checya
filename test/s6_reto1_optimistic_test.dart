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
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

import 'support/fake_auth_repository.dart';
import 'support/form_helpers.dart';

final _beca = Movement(
  id: 'tx-001',
  title: 'Beca',
  category: 'Beca',
  amount: 500,
  type: MovementType.income,
  date: DateTime(2026, 11, 1),
);
final _pasaje = Movement(
  id: 'tx-002',
  title: 'Pasaje',
  category: 'Transporte',
  amount: 20,
  type: MovementType.expense,
  date: DateTime(2026, 11, 2),
);
final _nuevo = Movement(
  id: 'tx-003',
  title: 'Venta de apuntes',
  category: 'Ingreso extra',
  amount: 80,
  type: MovementType.income,
  date: DateTime(2026, 11, 3),
);

/// La lectura funciona; las escrituras esperan a [gate] y luego responden
/// bien o fallan según [failWrites].
class _GatedRepository extends InMemoryWalletRepository {
  _GatedRepository({this.failWrites = false})
    : super(latency: Duration.zero, movements: [_beca, _pasaje]);

  final bool failWrites;
  Completer<void> gate = Completer<void>();

  Future<WalletSummary> _gated(Future<WalletSummary> Function() op) async {
    await gate.future;
    if (failWrites) throw Exception('rechazado por el servidor');
    return op();
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) =>
      _gated(() => super.addMovement(movement));

  @override
  Future<WalletSummary> updateMovement(Movement movement) =>
      _gated(() => super.updateMovement(movement));

  @override
  Future<WalletSummary> softDelete(String movementId) =>
      _gated(() => super.softDelete(movementId));
}

_GatedRepository _open({bool failWrites = false}) =>
    _GatedRepository(failWrites: failWrites)..gate.complete();

final _ready = MovementsReady(WalletSummary(movements: [_beca, _pasaje]));

/// Reto 1 (S6) — Actualización optimista con rollback.
void main() {
  group('bloc optimista', () {
    blocTest<MovementsBloc, MovementsState>(
      'éxito: [pendiente con el cambio, sincronizado]',
      build: () => MovementsBloc(repository: _open(), optimistic: true),
      seed: () => _ready,
      act: (bloc) => bloc.add(MovementAdded(_nuevo)),
      expect: () => [
        MovementsReady(
          WalletSummary(movements: [_beca, _pasaje, _nuevo]),
          sync: SyncStatus.pending,
        ),
        MovementsReady(WalletSummary(movements: [_beca, _pasaje, _nuevo])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'fallo en alta: rollback al resumen confirmado + mensaje',
      build: () =>
          MovementsBloc(repository: _open(failWrites: true), optimistic: true),
      seed: () => _ready,
      act: (bloc) => bloc.add(MovementAdded(_nuevo)),
      expect: () => [
        MovementsReady(
          WalletSummary(movements: [_beca, _pasaje, _nuevo]),
          sync: SyncStatus.pending,
        ),
        MovementsFailure(
          MovementsBloc.addFailureMessage,
          previous: _ready.copyWith(sync: SyncStatus.rolledBack),
        ),
      ],
    );

    final pasajeCaro = _pasaje.copyWith(title: 'Pasaje caro', amount: 999);

    blocTest<MovementsBloc, MovementsState>(
      'fallo en edición: vuelve el título y el monto originales',
      build: () =>
          MovementsBloc(repository: _open(failWrites: true), optimistic: true),
      seed: () => _ready,
      act: (bloc) => bloc.add(MovementUpdated(pasajeCaro)),
      expect: () => [
        MovementsReady(
          WalletSummary(movements: [_beca, pasajeCaro]),
          sync: SyncStatus.pending,
        ),
        MovementsFailure(
          MovementsBloc.updateFailureMessage,
          previous: _ready.copyWith(sync: SyncStatus.rolledBack),
        ),
      ],
      verify: (bloc) {
        final previous = (bloc.state as MovementsFailure).previous!;
        expect(previous.summary.balance, 480); // ningún dato falso
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'fallo al mover a la papelera: la fila reaparece',
      build: () =>
          MovementsBloc(repository: _open(failWrites: true), optimistic: true),
      seed: () => _ready,
      act: (bloc) => bloc.add(const MovementTrashed('tx-001')),
      expect: () => [
        MovementsReady(
          WalletSummary(movements: [_pasaje]),
          sync: SyncStatus.pending,
        ),
        MovementsFailure(
          MovementsBloc.trashFailureMessage,
          previous: _ready.copyWith(sync: SyncStatus.rolledBack),
        ),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'con stream activo, el rollback usa lo último confirmado',
      build: () =>
          MovementsBloc(repository: _open(failWrites: true), optimistic: true),
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(MovementAdded(_nuevo));
      },
      expect: () => [
        const MovementsLoading(),
        _ready,
        MovementsReady(
          WalletSummary(movements: [_beca, _pasaje, _nuevo]),
          sync: SyncStatus.pending,
        ),
        MovementsFailure(
          MovementsBloc.addFailureMessage,
          previous: _ready.copyWith(sync: SyncStatus.rolledBack),
        ),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'sin optimista (taller) la lista espera la confirmación',
      build: () => MovementsBloc(repository: _open()),
      seed: () => _ready,
      act: (bloc) => bloc.add(MovementAdded(_nuevo)),
      expect: () => [
        _ready.copyWith(isSaving: true),
        MovementsReady(WalletSummary(movements: [_beca, _pasaje, _nuevo])),
      ],
    );
  });

  group('interfaz', () {
    testWidgets('la fila aparece al instante con «Sincronizando…» y, si falla, '
        'desaparece y se muestra «Cambio revertido»', (tester) async {
      useTallView(tester);
      final repository = _GatedRepository(failWrites: true);
      await tester.pumpWidget(
        WalletApp(
          authRepository: signedInAuth(),
          firebaseStatus: const FirebaseStatus.notConfigured(),
          repository: repository,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('S/ 480.00'), findsOneWidget);

      await addViaForm(tester, title: 'Venta de apuntes', amount: '80');
      await settleSheet(tester);

      // Optimista: ya se ve, con el saldo provisional.
      expect(find.text('Venta de apuntes'), findsOneWidget);
      expect(find.text(SyncIndicator.pendingText), findsOneWidget);
      expect(find.text('S/ 560.00'), findsOneWidget);

      repository.gate.complete();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      // Rollback: sin dato falso, con aviso y estado de sincronización.
      expect(find.text('Venta de apuntes'), findsNothing);
      expect(find.text('S/ 480.00'), findsOneWidget);
      expect(find.text(SyncIndicator.rolledBackText), findsOneWidget);
      expect(find.text(MovementsBloc.addFailureMessage), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });
}
