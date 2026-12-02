import 'package:flutter_test/flutter_test.dart';
import 'package:conversor_de_moedas/models/currency_model.dart';

void main() {
  group('CurrencyModel Tests', () {
    test('Deve instanciar CurrencyModel a partir do JSON da AwesomeAPI com sucesso', () {
      final jsonSample = {
        'code': 'USD',
        'codein': 'BRL',
        'name': 'Dólar Americano/Real Brasileiro',
        'high': '5.8500',
        'low': '5.7900',
        'varBid': '0.015',
        'pctChange': '0.26',
        'bid': '5.80',
        'ask': '5.82',
        'timestamp': '1732474800',
        'create_date': '2024-11-24 15:00:00',
      };

      final currency = CurrencyModel.fromJson(jsonSample);

      expect(currency.code, 'USD');
      expect(currency.name, 'Dólar Americano/Real Brasileiro');
      expect(currency.bid, 5.80);
      expect(currency.high, 5.85);
      expect(currency.low, 5.79);
      expect(currency.pctChange, 0.26);
      expect(currency.createDate, '2024-11-24 15:00:00');
    });

    test('Deve converter valor em Reais para moeda estrangeira corretamente', () {
      const currency = CurrencyModel(
        code: 'USD',
        name: 'Dólar Americano',
        bid: 5.00,
        high: 5.10,
        low: 4.90,
        pctChange: 1.5,
        createDate: '2024-11-24 15:00:00',
      );

      // 100 Reais / 5.00 = 20 Dólares
      final result = currency.convertFromBrl(100.0);
      expect(result, 20.0);
    });

    test('Deve converter entre quaisquer moedas (ex: Dólar para Real)', () {
      const usd = CurrencyModel(
        code: 'USD',
        name: 'Dólar',
        bid: 5.00,
        high: 5.10,
        low: 4.90,
        pctChange: 0.0,
        createDate: '',
      );

      // 100 USD -> BRL = 100 * 5.0 / 1.0 = 500 BRL
      final result = CurrencyModel.convert(
        amount: 100.0,
        from: usd,
        to: CurrencyModel.brl,
      );
      expect(result, 500.0);
    });

    test('Deve converter entre moedas cruzadas (ex: Euro para Dólar)', () {
      const eur = CurrencyModel(
        code: 'EUR',
        name: 'Euro',
        bid: 6.00,
        high: 6.10,
        low: 5.90,
        pctChange: 0.0,
        createDate: '',
      );
      const usd = CurrencyModel(
        code: 'USD',
        name: 'Dólar',
        bid: 5.00,
        high: 5.10,
        low: 4.90,
        pctChange: 0.0,
        createDate: '',
      );

      // 100 EUR = 600 BRL. 600 BRL / 5.0 USD = 120 USD.
      final result = CurrencyModel.convert(
        amount: 100.0,
        from: eur,
        to: usd,
      );
      expect(result, 120.0);
    });

    test('Deve suportar Solana (SOL)', () {
      const sol = CurrencyModel(
        code: 'SOL',
        name: 'Solana',
        bid: 400.0,
        high: 420.0,
        low: 390.0,
        pctChange: -2.5,
        createDate: '2026-11-24 18:00:00',
      );

      // 800 BRL para SOL: 800 / 400 = 2 SOL
      final result = sol.convertFromBrl(800.0);
      expect(result, 2.0);
    });
  });
}
