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
import 'package:wallet_unsaac/features/wallet/presentation/pages/trash_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

import 'support/fake_auth_repository.dart';
import 'support/form_helpers.dart';

final _beca = Movement(
  id: 'tx-001',
  title: 'Beca de comedor',
  category: 'Beca',
  amount: 450,
  type: MovementType.income,
  date: DateTime(2026, 11, 3),
);
final _pasaje = Movement(
  id: 'tx-002',
  title: 'Pasajes al campus',
  category: 'Transporte',
  amount: 48,
  type: MovementType.expense,
  date: DateTime(2026, 11, 6),
);

/// Reto 3 (S6) — Papelera y restauración.
void main() {
  group('repositorio', () {
    test('eliminar → papelera → restaurar conserva id y auditoría', () async {
      var now = DateTime(2026, 12, 1, 10);
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: const [],
        clock: () => now,
      );
      await repository.addMovement(_beca);
      final created = (await repository.loadSummary()).movements.single;

      now = DateTime(2026, 12, 1, 11);
      final afterDelete = await repository.softDelete('tx-001');
      expect(afterDelete.isEmpty, isTrue);
      final trash = await repository.watchTrash().first;
      expect(trash.single.id, 'tx-001');
      expect(trash.single.deletedAt, now);

      now = DateTime(2026, 12, 1, 12);
      final afterRestore = await repository.restore('tx-001');
      final restored = afterRestore.movements.single;
      expect(restored.id, 'tx-001');
      expect(restored.isDeleted, isFalse);
      expect(restored.createdAt, created.createdAt);
      expect(restored.createdBy, created.createdBy);
      expect(restored.updatedAt, now);
      expect(await repository.watchTrash().first, isEmpty);
    });

    test('restaurar un id activo o inexistente no cambia nada', () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [_beca],
      );
      final before = await repository.loadSummary();
      expect(await repository.restore('tx-001'), before);
      expect(await repository.restore('no-existe'), before);
    });
  });

  group('bloc', () {
    blocTest<MovementsBloc, MovementsState>(
      'MovementTrashed y MovementRestored: el saldo sale y vuelve',
      build: () => MovementsBloc(
        repository: InMemoryWalletRepository(
          latency: Duration.zero,
          movements: [_beca, _pasaje],
        ),
        optimistic: true,
      ),
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const MovementTrashed('tx-001'));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const MovementRestored('tx-001'));
      },
      expect: () => [
        const MovementsLoading(),
        MovementsReady(WalletSummary(movements: [_beca, _pasaje])),
        MovementsReady(
          WalletSummary(movements: [_pasaje]),
          sync: SyncStatus.pending,
        ),
        MovementsReady(WalletSummary(movements: [_pasaje])),
        // Restaurado: vuelve a su posición original (mismo id).
        MovementsReady(WalletSummary(movements: [_beca, _pasaje])),
      ],
    );
  });

  group('interfaz', () {
    testWidgets('ciclo completo: eliminar, ver en la papelera y restaurar', (
      tester,
    ) async {
      useTallView(tester);
      await tester.pumpWidget(
        WalletApp(
          authRepository: signedInAuth(),
          firebaseStatus: const FirebaseStatus.notConfigured(),
          repository: InMemoryWalletRepository(
            latency: Duration.zero,
            movements: [_beca, _pasaje],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('S/ 402.00'), findsOneWidget);

      // 1) Eliminar con confirmación → papelera.
      await tester.tap(find.byTooltip(MovementTile.deleteTooltip(_beca)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(WalletHomePage.trashConfirmLabel));
      await tester.pumpAndSettle();
      expect(find.text('Beca de comedor'), findsNothing);
      expect(find.text('-S/ 48.00'), findsOneWidget);

      // 2) La papelera se reconstruye desde el repositorio.
      ScaffoldMessenger.of(
        tester.element(find.byType(WalletHomePage)),
      ).hideCurrentSnackBar();
      await tester.tap(find.byTooltip(WalletHomePage.trashTooltip));
      await tester.pumpAndSettle();
      expect(find.byType(TrashPage), findsOneWidget);
      expect(find.text('Beca de comedor'), findsOneWidget);
      expect(find.byKey(const ValueKey('tx-001')), findsOneWidget);

      // 3) Restaurar: sale de la papelera y vuelve a la lista con el id.
      await tester.tap(find.byTooltip(TrashPage.restoreTooltip(_beca)));
      await tester.pumpAndSettle();
      expect(find.text(TrashPage.emptyMessage), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Beca de comedor'), findsOneWidget);
      expect(find.byKey(const ValueKey('tx-001')), findsOneWidget);
      expect(find.text('S/ 402.00'), findsOneWidget);
    });

    testWidgets('«Deshacer» del SnackBar restaura sin entrar a la papelera', (
      tester,
    ) async {
      useTallView(tester);
      await tester.pumpWidget(
        WalletApp(
          authRepository: signedInAuth(),
          firebaseStatus: const FirebaseStatus.notConfigured(),
          repository: InMemoryWalletRepository(
            latency: Duration.zero,
            movements: [_beca, _pasaje],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(MovementTile.deleteTooltip(_pasaje)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(WalletHomePage.trashConfirmLabel));
      await tester.pumpAndSettle();
      expect(find.text('Pasajes al campus'), findsNothing);
      expect(find.text(WalletHomePage.trashedMessage), findsOneWidget);

      await tester.tap(find.text(WalletHomePage.undoLabel));
      await tester.pumpAndSettle();
      expect(find.text('Pasajes al campus'), findsOneWidget);
    });

    testWidgets('el borrado definitivo pide confirmación irreversible', (
      tester,
    ) async {
      useTallView(tester);
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: [_beca],
      );
      await repository.softDelete('tx-001');
      await tester.pumpWidget(
        WalletApp(
          authRepository: signedInAuth(),
          firebaseStatus: const FirebaseStatus.notConfigured(),
          repository: repository,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(WalletHomePage.trashTooltip));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(TrashPage.deleteTooltip(_beca)));
      await tester.pumpAndSettle();
      expect(find.textContaining('no se puede deshacer'), findsOneWidget);
      await tester.tap(find.text(TrashPage.deleteForeverLabel));
      await tester.pumpAndSettle();

      expect(find.text(TrashPage.emptyMessage), findsOneWidget);
      expect(await repository.watchTrash().first, isEmpty);
    });
  });
}
