import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/exchange/data/repositories/http_exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_rate_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_rate_bloc.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_rate_event.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_rate_state.dart';
import 'package:wallet_unsaac/features/exchange/presentation/widgets/exchange_rate_card.dart';

const _rateJson = {
  'result': 'success',
  'base_code': 'USD',
  'time_last_update_utc': 'Wed, 30 Dec 2026 00:02:32 +0000',
  'rates': {'PEN': 3.502, 'EUR': 0.92},
};

const _sampleRate = ExchangeRate(
  baseCurrency: 'USD',
  targetCurrency: 'PEN',
  rate: 3.502,
  updatedLabel: 'Wed, 30 Dec 2026 00:02:32 +0000',
);

class _FakeExchangeRateRepository implements ExchangeRateRepository {
  _FakeExchangeRateRepository({this.result, this.error});

  ExchangeRate? result;
  ExchangeException? error;
  int calls = 0;

  @override
  Future<ExchangeRate> fetchUsdToPen() async {
    calls++;
    if (error != null) throw error!;
    return result!;
  }
}

HttpExchangeRateRepository _repo(MockClient client, {int retries = 1}) {
  return HttpExchangeRateRepository(
    client: client,
    endpoint: Uri.parse('https://example.test/v6/latest/USD'),
    timeout: const Duration(milliseconds: 120),
    maxRetries: retries,
    retryDelay: Duration.zero,
  );
}

void main() {
  group('Reto 1 (S7) · HttpExchangeRateRepository', () {
    test('decodifica USD → PEN y convierte desde soles', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode(_rateJson), 200),
      );
      final rate = await _repo(client).fetchUsdToPen();

      expect(rate.baseCurrency, 'USD');
      expect(rate.targetCurrency, 'PEN');
      expect(rate.rate, 3.502);
      expect(rate.convertFromTarget(350.2), closeTo(100.0, 0.001));
    });

    test('reintenta 500 y luego falla con server', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('err', 503);
      });

      await expectLater(
        _repo(client).fetchUsdToPen(),
        throwsA(
          isA<ExchangeException>().having(
            (e) => e.reason,
            'reason',
            ExchangeFailureReason.server,
          ),
        ),
      );
      expect(calls, 2);
    });

    test('traduce JSON sin tasa PEN como invalidResponse', () async {
      final client = MockClient(
        (_) async => http.Response('{"rates": {}}', 200),
      );
      await expectLater(
        _repo(client).fetchUsdToPen(),
        throwsA(
          isA<ExchangeException>().having(
            (e) => e.reason,
            'reason',
            ExchangeFailureReason.invalidResponse,
          ),
        ),
      );
    });

    test('traduce timeout y falla de red', () async {
      final timeoutClient = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        return http.Response(jsonEncode(_rateJson), 200);
      });
      await expectLater(
        _repo(timeoutClient, retries: 0).fetchUsdToPen(),
        throwsA(
          isA<ExchangeException>().having(
            (e) => e.reason,
            'reason',
            ExchangeFailureReason.timeout,
          ),
        ),
      );

      final netClient = MockClient(
        (_) async => throw http.ClientException('offline'),
      );
      await expectLater(
        _repo(netClient, retries: 0).fetchUsdToPen(),
        throwsA(
          isA<ExchangeException>().having(
            (e) => e.reason,
            'reason',
            ExchangeFailureReason.network,
          ),
        ),
      );
    });
  });

  group('Reto 1 (S7) · ExchangeRateBloc y tarjeta', () {
    blocTest<ExchangeRateBloc, ExchangeRateState>(
      'emite carga y cotización lista',
      build: () => ExchangeRateBloc(
        repository: _FakeExchangeRateRepository(result: _sampleRate),
      ),
      act: (bloc) => bloc.add(const ExchangeRateRequested()),
      expect: () => const [
        ExchangeRateLoading(),
        ExchangeRateReady(_sampleRate),
      ],
    );

    testWidgets('muestra error y recupera con Reintentar', (tester) async {
      final repo = _FakeExchangeRateRepository(
        error: const ExchangeException(
          ExchangeFailureReason.network,
          ExchangeMessages.network,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => ExchangeRateBloc(repository: repo),
            child: const Scaffold(body: ExchangeRateCard(balancePen: 350.2)),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('exchange_refresh')));
      await tester.pumpAndSettle();
      expect(find.text(ExchangeMessages.network), findsOneWidget);

      repo.error = null;
      repo.result = _sampleRate;
      await tester.tap(find.byKey(const Key('exchange_retry')));
      await tester.pumpAndSettle();

      expect(find.text('1 USD = S/ 3.502'), findsOneWidget);
      expect(find.textContaining('US\$ 100.00'), findsOneWidget);
      expect(repo.calls, 2);
    });
  });
}
