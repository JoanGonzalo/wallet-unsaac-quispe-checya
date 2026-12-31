import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/dashboard/domain/services/dashboard_csv_exporter.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

void main() {
  group('Reto 3 (S8) · Exportación de resumen a CSV', () {
    test('genera encabezado, filas por categoría y escapa comas/comillas', () {
      const data = DashboardData(
        income: 1200,
        expenses: 250,
        balance: 950,
        byCategory: [
          CategoryTotal(category: 'Trabajo', total: 1200, count: 1),
          CategoryTotal(category: 'Comida, "café"', total: 250.5, count: 3),
        ],
        byMonth: [],
        movementCount: 4,
      );

      final csv = DashboardCsvExporter.exportCategories(data);
      final lines = csv.trim().split('\n');
      expect(lines[0], 'categoria,movimientos,total_pen');
      expect(lines[1], 'Trabajo,1,1200.00');
      expect(lines[2], '"Comida, ""café""",3,250.50');
      // Nunca exporta identificadores sensibles ni credenciales.
      expect(csv.toLowerCase(), isNot(contains('uid')));
      expect(csv.toLowerCase(), isNot(contains('email')));
      expect(csv.toLowerCase(), isNot(contains('token')));
    });

    test('con panel vacío devuelve únicamente la cabecera', () {
      const empty = DashboardData(
        income: 0,
        expenses: 0,
        balance: 0,
        byCategory: [],
        byMonth: [],
        movementCount: 0,
      );
      expect(
        DashboardCsvExporter.exportCategories(empty),
        'categoria,movimientos,total_pen\n',
      );
    });

    testWidgets('botón exportar copia el CSV al portapapeles y muestra aviso', (
      tester,
    ) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            copiedText = args['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final repo = InMemoryWalletRepository(latency: Duration.zero);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) =>
                MovementsBloc(repository: repo)..add(const MovementsStarted()),
            child: const DashboardPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dashboard_export_csv')));
      await tester.pumpAndSettle();

      expect(find.text('Resumen CSV copiado al portapapeles.'), findsOneWidget);
      expect(copiedText, isNotNull);
      expect(copiedText, startsWith('categoria,movimientos,total_pen\n'));
      expect(copiedText, contains('Trabajo,'));
    });
  });
}
