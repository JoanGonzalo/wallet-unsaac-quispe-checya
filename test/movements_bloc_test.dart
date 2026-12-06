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
      build: () =>
          MovementsBloc(repository: const FailingWalletRepository()),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => const [
        MovementsLoading(),
        MovementsFailure(MovementsBloc.loadFailureMessage),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite error cuando falla el alta',
      build: () =>
          MovementsBloc(repository: const FailingWalletRepository()),
      act: (bloc) => bloc.add(MovementAdded(_newMovement)),
      expect: () => const [MovementsFailure(MovementsBloc.addFailureMessage)],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite error cuando falla la eliminación',
      build: () =>
          MovementsBloc(repository: const FailingWalletRepository()),
      act: (bloc) => bloc.add(const MovementRemoved('tx-001')),
      expect: () => const [
        MovementsFailure(MovementsBloc.removeFailureMessage),
      ],
    );
  });
}
