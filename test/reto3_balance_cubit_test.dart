import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/balance_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/balance_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

/// Repositorio que siempre falla.
class _FailingRepository implements WalletRepository {
  int calls = 0;

  @override
  Future<WalletSummary> loadSummary() async {
    calls++;
    throw Exception('sin red');
  }
}

/// Falla la primera vez y responde con datos a partir de la segunda.
class _FailOnceRepository implements WalletRepository {
  int calls = 0;
  final _inner = InMemoryWalletRepository(latency: Duration.zero);

  @override
  Future<WalletSummary> loadSummary() async {
    calls++;
    if (calls == 1) throw Exception('sin red');
    return _inner.loadSummary();
  }
}

/// Repositorio controlado manualmente con un Completer.
class _PendingRepository implements WalletRepository {
  final completer = Completer<WalletSummary>();

  @override
  Future<WalletSummary> loadSummary() => completer.future;
}

/// Reto 3 — Saldo con estados de carga, éxito y error.
void main() {
  final isSuccessWithDemoData = isA<BalanceSuccess>().having(
    (s) => s.summary.movements.length,
    'cantidad de movimientos',
    7,
  );

  group('BalanceCubit', () {
    test('el estado inicial es BalanceInitial', () {
      final cubit = BalanceCubit(
        InMemoryWalletRepository(latency: Duration.zero),
      );
      expect(cubit.state, const BalanceInitial());
    });

    blocTest<BalanceCubit, BalanceState>(
      'éxito: emite Loading y luego Success con el resumen',
      build: () =>
          BalanceCubit(InMemoryWalletRepository(latency: Duration.zero)),
      act: (cubit) => cubit.load(),
      expect: () => [const BalanceLoading(), isSuccessWithDemoData],
    );

    late _FailingRepository failing;
    blocTest<BalanceCubit, BalanceState>(
      'fallo: emite Loading y luego Failure con mensaje comprensible',
      setUp: () => failing = _FailingRepository(),
      build: () => BalanceCubit(failing),
      act: (cubit) => cubit.load(),
      expect: () => const [
        BalanceLoading(),
        BalanceFailure(BalanceCubit.failureMessage),
      ],
      verify: (_) => expect(failing.calls, 1),
    );

    late _FailOnceRepository failOnce;
    blocTest<BalanceCubit, BalanceState>(
      'reintento: tras un fallo vuelve a consultar y emite Success',
      setUp: () => failOnce = _FailOnceRepository(),
      build: () => BalanceCubit(failOnce),
      act: (cubit) async {
        await cubit.load();
        await cubit.retry();
      },
      expect: () => [
        const BalanceLoading(),
        const BalanceFailure(BalanceCubit.failureMessage),
        const BalanceLoading(),
        isSuccessWithDemoData,
      ],
      verify: (_) => expect(failOnce.calls, 2),
    );

    blocTest<BalanceCubit, BalanceState>(
      'refresh con datos no vuelve a mostrar carga',
      build: () =>
          BalanceCubit(InMemoryWalletRepository(latency: Duration.zero)),
      act: (cubit) async {
        await cubit.load();
        await cubit.refresh();
      },
      expect: () => [
        const BalanceLoading(),
        isSuccessWithDemoData,
        isSuccessWithDemoData,
      ],
    );

    test('no emite si el Cubit se cierra antes de que responda el '
        'repositorio (isClosed)', () async {
      final repository = _PendingRepository();
      final cubit = BalanceCubit(repository);

      final loading = cubit.load();
      await cubit.close();
      repository.completer.complete(const WalletSummary(movements: []));

      await expectLater(loading, completes);
      expect(cubit.state, const BalanceLoading());
    });
  });

  group('WalletHomePage con BalanceCubit', () {
    testWidgets('muestra el indicador de carga y luego el estado de éxito', (
      tester,
    ) async {
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          repository: InMemoryWalletRepository(
            latency: const Duration(milliseconds: 300),
          ),
        ),
      );

      expect(find.byKey(WalletHomePage.loadingKey), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.byKey(WalletHomePage.loadingKey), findsNothing);
      expect(find.text('Saldo disponible'), findsOneWidget);
      expect(find.text('S/ 1,274.60'), findsOneWidget);
      expect(find.text('Sueldo de prácticas'), findsOneWidget);
    });

    testWidgets('el error muestra mensaje y Reintentar vuelve a consultar', (
      tester,
    ) async {
      final repository = _FailOnceRepository();
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          repository: repository,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(BalanceCubit.failureMessage), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(repository.calls, 2);
      expect(find.text(BalanceCubit.failureMessage), findsNothing);
      expect(find.text('S/ 1,274.60'), findsOneWidget);
    });

    testWidgets('deslizar para actualizar recarga el resumen', (tester) async {
      final repository = _CountingDemoRepository();
      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          repository: repository,
        ),
      );
      await tester.pumpAndSettle();
      expect(repository.calls, 1);

      await tester.fling(
        find.text('Hola, estudiante UNSAAC'),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(repository.calls, 2);
      expect(find.byType(RefreshIndicator), findsOneWidget);
    });
  });
}

class _CountingDemoRepository implements WalletRepository {
  int calls = 0;
  final _inner = InMemoryWalletRepository(latency: Duration.zero);

  @override
  Future<WalletSummary> loadSummary() {
    calls++;
    return _inner.loadSummary();
  }
}
