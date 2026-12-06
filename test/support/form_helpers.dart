import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/movement_form_sheet.dart';

/// Sesión 6: el alta pasa por el formulario. Pulsa [trigger] ('Ingreso',
/// 'Egreso' o la acción del estado vacío), completa la hoja y guarda.
/// Deja el último `pump` al llamador para poder observar estados
/// intermedios (guardando, sincronizando).
Future<void> addViaForm(
  WidgetTester tester, {
  String trigger = 'Ingreso',
  String title = 'Ingreso de prueba',
  String amount = '50',
  String? category,
}) async {
  await tester.tap(find.text(trigger).first);
  await tester.pumpAndSettle();
  expect(find.byType(MovementFormSheet), findsOneWidget);
  await tester.enterText(find.byKey(MovementFormSheet.titleKey), title);
  if (category != null) {
    await tester.enterText(find.byKey(MovementFormSheet.categoryKey), category);
  }
  await tester.enterText(find.byKey(MovementFormSheet.amountKey), amount);
  await tester.tap(find.byKey(MovementFormSheet.saveKey));
}

/// Cierra la hoja (animación) sin esperar a que terminen otros timers.
Future<void> settleSheet(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Utilidad para pruebas que necesitan ver la pantalla completa.
void useTallView(WidgetTester tester, {Size size = const Size(900, 2400)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
