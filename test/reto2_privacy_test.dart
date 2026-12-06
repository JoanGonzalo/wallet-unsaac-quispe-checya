import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/utils/masked_amount.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubit/privacy_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/balance_card.dart';

import 'support/fake_auth_repository.dart';

/// Repositorio que cuenta cuántas veces se consulta, para comprobar que
/// ocultar/mostrar no recarga los datos.
class _CountingRepository extends InMemoryWalletRepository {
  _CountingRepository()
    : super(
        latency: Duration.zero,
        movements: [
          Movement(
            id: '1',
            title: 'Beca',
            category: 'Beca',
            amount: 500,
            type: MovementType.income,
            date: DateTime(2026, 11, 1),
          ),
          Movement(
            id: '2',
            title: 'Pasaje',
            category: 'Transporte',
            amount: 20,
            type: MovementType.expense,
            date: DateTime(2026, 11, 2),
          ),
        ],
      );

  int calls = 0;

  /// Sesión 6: el bloc lee con `watchSummary()`; se cuentan las
  /// suscripciones (el bloc y el indicador en vivo de S5).
  @override
  Stream<WalletSummary> watchSummary() {
    calls++;
    return super.watchSummary();
  }
}

/// Reto 2 — Saldo privado.
void main() {
  group('PrivacyCubit', () {
    test('el estado inicial muestra los importes', () {
      expect(PrivacyCubit().state, const PrivacyState(hideBalance: false));
    });

    blocTest<PrivacyCubit, PrivacyState>(
      'hide oculta los importes',
      build: PrivacyCubit.new,
      act: (cubit) => cubit.hide(),
      expect: () => const [PrivacyState(hideBalance: true)],
    );

    blocTest<PrivacyCubit, PrivacyState>(
      'show vuelve a mostrar los importes',
      build: PrivacyCubit.new,
      seed: () => const PrivacyState(hideBalance: true),
      act: (cubit) => cubit.show(),
      expect: () => const [PrivacyState(hideBalance: false)],
    );

    blocTest<PrivacyCubit, PrivacyState>(
      'toggle alterna oculto → visible',
      build: PrivacyCubit.new,
      act: (cubit) => cubit
        ..toggle()
        ..toggle(),
      expect: () => const [
        PrivacyState(hideBalance: true),
        PrivacyState(hideBalance: false),
      ],
    );
  });

  group('BalanceCard (widget aislado)', () {
    const summary = WalletSummary(movements: []);

    testWidgets('con hideBalance enmascara saldo, ingresos y egresos', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BalanceCard(
              summary: summary,
              hideBalance: true,
              onToggleVisibility: () {},
            ),
          ),
        ),
      );

      expect(find.text(kMaskedAmount), findsNWidgets(3));
      expect(find.text('S/ 0.00'), findsNothing);
      expect(find.byTooltip(BalanceCard.showTooltip), findsOneWidget);
    });

    testWidgets('el botón de ojo invoca el callback', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BalanceCard(
              summary: summary,
              onToggleVisibility: () => taps++,
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip(BalanceCard.hideTooltip));
      expect(taps, 1);
    });
  });

  testWidgets(
    'en la app, el ojo oculta todos los importes y los restaura exactos '
    'sin volver a consultar el repositorio',
    (tester) async {
      // Pantalla alta para que todos los movimientos estén construidos.
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repository = _CountingRepository();
      await tester.pumpWidget(
        WalletApp(
          authRepository: signedInAuth(),
          firebaseStatus: const FirebaseStatus.notConfigured(),
          repository: repository,
        ),
      );
      await tester.pumpAndSettle();
      final subscriptions = repository.calls;
      expect(subscriptions, greaterThan(0));

      expect(find.text('S/ 480.00'), findsOneWidget); // saldo
      expect(find.text('+ S/ 500.00'), findsOneWidget); // movimiento

      await tester.tap(find.byTooltip(BalanceCard.hideTooltip));
      await tester.pumpAndSettle();

      // 3 en la tarjeta (saldo, ingresos, egresos) + 2 movimientos.
      expect(find.text(kMaskedAmount), findsNWidgets(5));
      expect(find.text('S/ 480.00'), findsNothing);
      expect(find.text('+ S/ 500.00'), findsNothing);
      expect(find.byTooltip(BalanceCard.showTooltip), findsOneWidget);

      await tester.tap(find.byTooltip(BalanceCard.showTooltip));
      await tester.pumpAndSettle();

      expect(find.text('S/ 480.00'), findsOneWidget);
      expect(find.text('S/ 500.00'), findsOneWidget); // ingresos
      expect(find.text('S/ 20.00'), findsOneWidget); // egresos
      expect(find.text('- S/ 20.00'), findsOneWidget);
      expect(find.text(kMaskedAmount), findsNothing);
      // Ocultar/mostrar no abre suscripciones nuevas al repositorio.
      expect(repository.calls, subscriptions);
    },
  );
}
