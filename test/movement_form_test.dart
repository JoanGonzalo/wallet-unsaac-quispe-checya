import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_form_sheet.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_tile.dart';

import 'support/fake_auth_repository.dart';
import 'support/form_helpers.dart';

/// Sesión 6 (Paso 14): estado vacío, formulario validado, edición y
/// confirmación de eliminación sobre la app completa.
void main() {
  group('validaciones del formulario', () {
    test('título vacío o solo espacios', () {
      expect(MovementFormSheet.validateTitle(''), MovementFormSheet.titleError);
      expect(
        MovementFormSheet.validateTitle('   '),
        MovementFormSheet.titleError,
      );
      expect(MovementFormSheet.validateTitle('Pasaje'), isNull);
    });

    test('monto 0, negativo o no numérico', () {
      expect(
        MovementFormSheet.validateAmount('0'),
        MovementFormSheet.amountError,
      );
      expect(
        MovementFormSheet.validateAmount('-5'),
        MovementFormSheet.amountError,
      );
      expect(
        MovementFormSheet.validateAmount('abc'),
        MovementFormSheet.amountFormatError,
      );
      expect(MovementFormSheet.validateAmount('12,50'), isNull);
    });
  });

  Future<InMemoryWalletRepository> pumpApp(
    WidgetTester tester, {
    List<Movement> movements = const [],
  }) async {
    useTallView(tester);
    final repository = InMemoryWalletRepository(
      latency: Duration.zero,
      movements: movements,
    );
    await tester.pumpWidget(
      WalletApp(
        authRepository: signedInAuth(),
        firebaseStatus: const FirebaseStatus.notConfigured(),
        repository: repository,
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('estado vacío: mensaje y acción para registrar', (tester) async {
    await pumpApp(tester);

    expect(find.text(EmptyMovements.defaultMessage), findsOneWidget);
    expect(find.text(EmptyMovements.addLabel), findsOneWidget);
    expect(find.text('S/ 0.00'), findsWidgets);
  });

  testWidgets('alta desde el estado vacío: valida y luego agrega a la lista', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text(EmptyMovements.addLabel));
    await tester.pumpAndSettle();
    expect(find.text(MovementFormSheet.newTitle), findsOneWidget);

    // 1) Guardar vacío: la hoja no se cierra y muestra los dos errores.
    await tester.tap(find.byKey(MovementFormSheet.saveKey));
    await tester.pumpAndSettle();
    expect(find.text(MovementFormSheet.titleError), findsOneWidget);
    expect(find.text(MovementFormSheet.amountFormatError), findsOneWidget);
    expect(find.byType(MovementFormSheet), findsOneWidget);

    // 2) Monto 0 y negativo: siguen siendo inválidos.
    await tester.enterText(find.byKey(MovementFormSheet.titleKey), 'Pasaje');
    for (final invalid in ['0', '-12']) {
      await tester.enterText(find.byKey(MovementFormSheet.amountKey), invalid);
      await tester.tap(find.byKey(MovementFormSheet.saveKey));
      await tester.pumpAndSettle();
      expect(find.text(MovementFormSheet.amountError), findsOneWidget);
      expect(find.byType(MovementFormSheet), findsOneWidget);
    }

    // 3) Datos válidos: egreso (tipo por defecto) con categoría.
    await tester.enterText(
      find.byKey(MovementFormSheet.categoryKey),
      'Transporte',
    );
    await tester.enterText(find.byKey(MovementFormSheet.amountKey), '12.50');
    await tester.tap(find.byKey(MovementFormSheet.saveKey));
    await tester.pumpAndSettle();

    expect(find.byType(MovementFormSheet), findsNothing);
    expect(find.text(EmptyMovements.defaultMessage), findsNothing);
    expect(find.text('Pasaje'), findsOneWidget);
    expect(find.text('- S/ 12.50'), findsOneWidget);
    expect(find.text(MoneyFormat.soles(-12.5)), findsOneWidget); // saldo
  });

  testWidgets('el botón Ingreso abre el formulario con el tipo elegido', (
    tester,
  ) async {
    final repository = await pumpApp(tester);

    await addViaForm(tester, title: 'Beca', amount: '500', category: 'Beca');
    await tester.pumpAndSettle();

    final summary = await repository.loadSummary();
    expect(summary.movements.single.type, MovementType.income);
    expect(find.text('+ S/ 500.00'), findsOneWidget);
  });

  testWidgets('editar abre la misma hoja con los datos y conserva el id', (
    tester,
  ) async {
    final pasaje = Movement(
      id: 'tx-9',
      title: 'Pasaje',
      category: 'Transporte',
      amount: 20,
      type: MovementType.expense,
      date: DateTime(2026, 11, 2),
    );
    final repository = await pumpApp(tester, movements: [pasaje]);

    await tester.tap(find.byTooltip(MovementTile.editTooltip(pasaje)));
    await tester.pumpAndSettle();
    expect(find.text(MovementFormSheet.editTitle), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Pasaje'), findsOneWidget);

    await tester.enterText(
      find.byKey(MovementFormSheet.titleKey),
      'Pasaje ida',
    );
    await tester.tap(find.byKey(MovementFormSheet.saveKey));
    await tester.pumpAndSettle();

    final saved = (await repository.loadSummary()).movements.single;
    expect(saved.id, 'tx-9');
    expect(saved.title, 'Pasaje ida');
    expect(find.text('Pasaje ida'), findsOneWidget);
  });

  testWidgets('eliminar pide confirmación con el título; cancelar no borra', (
    tester,
  ) async {
    final beca = Movement(
      id: 'tx-1',
      title: 'Beca de comedor',
      category: 'Beca',
      amount: 450,
      type: MovementType.income,
      date: DateTime(2026, 11, 3),
    );
    await pumpApp(tester, movements: [beca]);

    await tester.tap(find.byTooltip(MovementTile.deleteTooltip(beca)));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('«Beca de comedor»'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Beca de comedor'), findsOneWidget);

    await tester.tap(find.byTooltip(MovementTile.deleteTooltip(beca)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(WalletHomePage.trashConfirmLabel));
    await tester.pumpAndSettle();
    expect(find.text('Beca de comedor'), findsNothing);
    expect(find.text(EmptyMovements.defaultMessage), findsOneWidget);
  });

  testWidgets('las filas usan ValueKey con el id del movimiento', (
    tester,
  ) async {
    await pumpApp(
      tester,
      movements: [
        Movement(
          id: 'tx-a',
          title: 'A',
          category: 'X',
          amount: 1,
          type: MovementType.income,
          date: DateTime(2026, 11, 1),
        ),
      ],
    );
    expect(find.byKey(const ValueKey('tx-a')), findsOneWidget);
    expect(find.byType(ListView), findsOneWidget);
  });
}
