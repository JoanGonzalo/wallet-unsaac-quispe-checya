import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

import 'support/failing_wallet_repository.dart';

/// Semilla determinista: dos movimientos con fechas fijas. Con ella el
/// estado esperado se escribe sin cálculos ocultos.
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

final _seed = [_income, _expense];

final _newMovement = Movement(
  id: 'tx-003',
  title: 'Venta de apuntes',
  category: 'Ingreso extra',
  amount: 80,
  type: MovementType.income,
  date: DateTime(2026, 11, 3),
);

/// Cuenta suscripciones abiertas y vivas a `watchSummary()`.
class _TrackingRepository extends InMemoryWalletRepository {
  _TrackingRepository() : super(latency: Duration.zero, movements: _seed);

  int active = 0;
  int opened = 0;

  @override
  Stream<WalletSummary> watchSummary() {
    StreamSubscription<WalletSummary>? inner;
    late final StreamController<WalletSummary> controller;
    controller = StreamController<WalletSummary>(
      onListen: () {
        active++;
        opened++;
        inner = super.watchSummary().listen(
          controller.add,
          onError: controller.addError,
        );
      },
      onCancel: () {
        active--;
        return inner?.cancel();
      },
    );
    return controller.stream;
  }
}

/// Repositorio sin latencia y con una copia propia de la semilla.
MovementsBloc _buildBloc() => MovementsBloc(
  repository: InMemoryWalletRepository(
    latency: Duration.zero,
    movements: _seed,
  ),
);

void main() {
  group('MovementsBloc', () {
    test('inicia en MovementsInitial', () {
      final bloc = _buildBloc();
      expect(bloc.state, const MovementsInitial());
      bloc.close();
    });

    blocTest<MovementsBloc, MovementsState>(
      'emite [cargando, listo] al iniciar',
      build: _buildBloc,
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        MovementsReady(WalletSummary(movements: _seed)),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite el resumen con el movimiento nuevo al agregar',
      build: _buildBloc,
      act: (bloc) => bloc.add(MovementAdded(_newMovement)),
      expect: () => [
        MovementsReady(WalletSummary(movements: [..._seed, _newMovement])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite el resumen sin el movimiento al eliminar',
      build: _buildBloc,
      act: (bloc) => bloc.add(const MovementRemoved('tx-001')),
      expect: () => [
        MovementsReady(WalletSummary(movements: [_expense])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'no emite si el resumen no cambia',
      build: _buildBloc,
      seed: () => MovementsReady(WalletSummary(movements: _seed)),
      act: (bloc) => bloc.add(const MovementRemoved('tx-inexistente')),
      expect: () => <MovementsState>[],
    );

    blocTest<MovementsBloc, MovementsState>(
      'vacía el historial con MovementsCleared',
      build: _buildBloc,
      act: (bloc) => bloc.add(const MovementsCleared()),
      expect: () => [const MovementsReady(WalletSummary(movements: []))],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite carga y error cuando falla la lectura',
      build: () => MovementsBloc(repository: const FailingWalletRepository()),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => const [
        MovementsLoading(),
        MovementsFailure(MovementsBloc.loadFailureMessage),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite error cuando falla el alta',
      build: () => MovementsBloc(repository: const FailingWalletRepository()),
      act: (bloc) => bloc.add(MovementAdded(_newMovement)),
      expect: () => const [MovementsFailure(MovementsBloc.addFailureMessage)],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite error cuando falla la eliminación',
      build: () => MovementsBloc(repository: const FailingWalletRepository()),
      act: (bloc) => bloc.add(const MovementRemoved('tx-001')),
      expect: () => const [
        MovementsFailure(MovementsBloc.removeFailureMessage),
      ],
    );
  });

  /// Sesión 6 (Paso 13): el bloc reactivo. Tras `MovementsStarted` el stream
  /// del repositorio es la fuente de verdad; cada escritura llega también
  /// por él (los duplicados iguales se descartan).
  group('MovementsBloc reactivo (S6)', () {
    late InMemoryWalletRepository repository;

    setUp(() {
      repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: _seed,
      );
    });

    final edited = Movement(
      id: 'tx-002',
      title: 'Pasaje corregido',
      category: 'Transporte',
      amount: 35,
      type: MovementType.expense,
      date: DateTime(2026, 11, 2),
    );

    blocTest<MovementsBloc, MovementsState>(
      'alta: [cargando, listo, guardando, listo con el nuevo]',
      build: () => MovementsBloc(repository: repository),
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(MovementAdded(_newMovement));
      },
      expect: () => [
        const MovementsLoading(),
        MovementsReady(WalletSummary(movements: _seed)),
        MovementsReady(WalletSummary(movements: _seed), isSaving: true),
        MovementsReady(WalletSummary(movements: [..._seed, _newMovement])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'actualización: el id se conserva y el saldo se recalcula',
      build: () => MovementsBloc(repository: repository),
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(MovementUpdated(edited));
      },
      expect: () => [
        const MovementsLoading(),
        MovementsReady(WalletSummary(movements: _seed)),
        MovementsReady(WalletSummary(movements: _seed), isSaving: true),
        MovementsReady(WalletSummary(movements: [_income, edited])),
      ],
      verify: (bloc) {
        final summary = (bloc.state as MovementsReady).summary;
        expect(summary.balance, 465);
        expect(summary.movements.last.id, 'tx-002');
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'baja: el stream deja de incluir el movimiento',
      build: () => MovementsBloc(repository: repository),
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const MovementRemoved('tx-001'));
      },
      expect: () => [
        const MovementsLoading(),
        MovementsReady(WalletSummary(movements: _seed)),
        MovementsReady(WalletSummary(movements: [_expense])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'un cambio hecho fuera del bloc (otro dispositivo) llega por el stream',
      build: () => MovementsBloc(repository: repository),
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await Future<void>.delayed(Duration.zero);
        await repository.addMovement(_newMovement);
      },
      expect: () => [
        const MovementsLoading(),
        MovementsReady(WalletSummary(movements: _seed)),
        MovementsReady(WalletSummary(movements: [..._seed, _newMovement])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'el filtro elegido se conserva cuando el stream emite',
      build: () => MovementsBloc(repository: repository),
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const MovementsFilterChanged(MovementFilter.income));
        await Future<void>.delayed(Duration.zero);
        await repository.addMovement(_newMovement);
      },
      skip: 2,
      expect: () => [
        MovementsReady(
          WalletSummary(movements: _seed),
          filter: MovementFilter.income,
        ),
        MovementsReady(
          WalletSummary(movements: [..._seed, _newMovement]),
          filter: MovementFilter.income,
        ),
      ],
    );

    test('reintentar reemplaza la suscripción (restartable)', () async {
      final tracking = _TrackingRepository();
      final bloc = MovementsBloc(repository: tracking)
        ..add(const MovementsStarted())
        ..add(const MovementsStarted())
        ..add(const MovementsStarted());
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(tracking.active, 1);
      expect(tracking.opened, 3);
      await bloc.close();
      // Al cerrar el bloc, emit.forEach cancela la suscripción.
      expect(tracking.active, 0);
    });

    blocTest<MovementsBloc, MovementsState>(
      'error del stream: Failure de carga con reintento posible',
      build: () => MovementsBloc(repository: const FailingWalletRepository()),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => const [
        MovementsLoading(),
        MovementsFailure(MovementsBloc.loadFailureMessage),
      ],
    );
  });
}
