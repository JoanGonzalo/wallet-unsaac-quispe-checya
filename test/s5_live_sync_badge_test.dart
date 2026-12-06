import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/live_sync_badge.dart';

import 'support/failing_wallet_repository.dart';

Widget _host(WalletRepository repository) => RepositoryProvider.value(
  value: repository,
  child: const MaterialApp(home: Scaffold(body: LiveSyncBadge())),
);

void main() {
  group('StreamBuilder sobre watchSummary (Sesión 5)', () {
    testWidgets('muestra espera y luego los datos en vivo', (tester) async {
      final repository = InMemoryWalletRepository(latency: Duration.zero);
      await tester.pumpWidget(_host(repository));
      expect(find.text('Conectando…'), findsOneWidget);

      await tester.pump();
      expect(find.text('En vivo · 7 movimientos'), findsOneWidget);

      await tester.runAsync(() => repository.removeMovement('tx-001'));
      await tester.pump();
      await tester.pump();
      expect(find.text('En vivo · 6 movimientos'), findsOneWidget);
    });

    testWidgets('si el stream falla muestra el error', (tester) async {
      await tester.pumpWidget(_host(const FailingWalletRepository()));
      await tester.pump();
      expect(find.text('Sin sincronización'), findsOneWidget);
    });
  });
}
