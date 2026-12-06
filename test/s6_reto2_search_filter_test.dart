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

Movement _m(
  String id,
  String title,
  String category,
  double amount,
  MovementType type,
) => Movement(
  id: id,
  title: title,
  category: category,
  amount: amount,
  type: type,
  date: DateTime(2026, 11, 1),
);

final _items = [
  _m('1', 'Beca de comedor', 'Beca', 450, MovementType.income),
  _m('2', 'Pensión universitaria', 'Educación', 350, MovementType.expense),
  _m('3', 'Pasajes al campus', 'Transporte', 48, MovementType.expense),
  _m('4', 'Venta de apuntes', 'Ingreso extra', 120, MovementType.income),
];
final _summary = WalletSummary(movements: _items);

List<String> _titles(MovementsReady state) =>
    state.visibleMovements.map((m) => m.title).toList();

/// Reto 2 (S6) — Búsqueda y filtro.
void main() {
  group('visibleMovements', () {
    test('busca por título sin distinguir mayúsculas ni tildes', () {
      final state = MovementsReady(_summary, query: 'PENSION');
      expect(_titles(state), ['Pensión universitaria']);
    });

    test('busca por categoría', () {
      final state = MovementsReady(_summary, query: 'transp');
      expect(_titles(state), ['Pasajes al campus']);
    });

    test('combina búsqueda y tipo', () {
      final state = MovementsReady(
        _summary,
        query: 'a',
        filter: MovementFilter.income,
      );
      expect(_titles(state), ['Beca de comedor', 'Venta de apuntes']);
    });

    test('sin coincidencias: lista vacía, saldo intacto', () {
      final state = MovementsReady(_summary, query: 'zzz');
      expect(state.visibleMovements, isEmpty);
      expect(state.isFiltering, isTrue);
      expect(state.summary.balance, 172);
    });
  });

  group('bloc', () {
    blocTest<MovementsBloc, MovementsState>(
      'MovementsSearchChanged guarda la búsqueda sin ir al repositorio',
      build: () => MovementsBloc(
        repository: InMemoryWalletRepository(latency: Duration.zero),
      ),
      seed: () => MovementsReady(_summary),
      act: (bloc) => bloc.add(const MovementsSearchChanged('beca')),
      expect: () => [MovementsReady(_summary, query: 'beca')],
    );

    blocTest<MovementsBloc, MovementsState>(
      'sin datos la búsqueda se ignora',
      build: () => MovementsBloc(
        repository: InMemoryWalletRepository(latency: Duration.zero),
      ),
      act: (bloc) => bloc.add(const MovementsSearchChanged('beca')),
      expect: () => <MovementsState>[],
    );
  });

  group('interfaz', () {
    Future<void> pump(WidgetTester tester, List<Movement> movements) async {
      useTallView(tester);
      await tester.pumpWidget(
        WalletApp(
          authRepository: signedInAuth(),
          firebaseStatus: const FirebaseStatus.notConfigured(),
          repository: InMemoryWalletRepository(
            latency: Duration.zero,
            movements: movements,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('escribir filtra la lista; el saldo no cambia', (tester) async {
      await pump(tester, _items);
      expect(find.text('S/ 172.00'), findsOneWidget);

      await tester.enterText(
        find.byKey(MovementSearchBar.searchKey),
        'apuntes',
      );
      await tester.pumpAndSettle();

      expect(find.text('Venta de apuntes'), findsOneWidget);
      expect(find.text('Beca de comedor'), findsNothing);
      expect(find.text('Pensión universitaria'), findsNothing);
      expect(find.text('S/ 172.00'), findsOneWidget);
    });

    testWidgets('ChoiceChip Egresos + búsqueda', (tester) async {
      await pump(tester, _items);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Egresos'));
      await tester.pumpAndSettle();
      expect(find.text('Pensión universitaria'), findsOneWidget);
      expect(find.text('Pasajes al campus'), findsOneWidget);
      expect(find.text('Beca de comedor'), findsNothing);

      await tester.enterText(find.byKey(MovementSearchBar.searchKey), 'campus');
      await tester.pumpAndSettle();
      expect(find.text('Pasajes al campus'), findsOneWidget);
      expect(find.text('Pensión universitaria'), findsNothing);
    });

    testWidgets('sin coincidencias: mensaje propio y «Limpiar filtros»', (
      tester,
    ) async {
      await pump(tester, _items);
      await tester.enterText(find.byKey(MovementSearchBar.searchKey), 'cine');
      await tester.pumpAndSettle();

      expect(
        find.text('Ningún movimiento coincide con «cine».'),
        findsOneWidget,
      );
      // El buscador sigue visible para corregir la búsqueda.
      expect(find.byKey(MovementSearchBar.searchKey), findsOneWidget);
      expect(find.text(EmptyMovements.defaultMessage), findsNothing);

      await tester.tap(find.text(EmptyMovements.clearLabel));
      await tester.pumpAndSettle();
      expect(find.text('Beca de comedor'), findsOneWidget);
      expect(find.text('Venta de apuntes'), findsOneWidget);
      final field = tester.widget<TextField>(
        find.byKey(MovementSearchBar.searchKey),
      );
      expect(field.controller!.text, isEmpty);
    });

    testWidgets('el filtro no rompe el estado vacío real', (tester) async {
      await pump(tester, const []);
      expect(find.byKey(MovementSearchBar.searchKey), findsNothing);
      expect(find.text(EmptyMovements.defaultMessage), findsOneWidget);
      expect(find.text(EmptyMovements.addLabel), findsOneWidget);
    });
  });
}
