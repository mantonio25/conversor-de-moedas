import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:conversor_de_moedas/screens/home_screen.dart';

void main() {
  group('CurrencyInputFormatter Tests', () {
    final formatter = CurrencyInputFormatter();

    test('Deve formatar dígitos como valor monetário brasileiro com ponto e vírgula', () {
      // Simulando a digitação de 1000000 (dez mil reais em centavos)
      final oldValue = TextEditingValue.empty;
      const newValue = TextEditingValue(text: '1000000');

      final result = formatter.formatEditUpdate(oldValue, newValue);

      expect(result.text, '10.000,00');
    });

    test('Deve formatar valores menores corretamente', () {
      final oldValue = TextEditingValue.empty;

      expect(formatter.formatEditUpdate(oldValue, const TextEditingValue(text: '1')).text, '0,01');
      expect(formatter.formatEditUpdate(oldValue, const TextEditingValue(text: '100')).text, '1,00');
      expect(formatter.formatEditUpdate(oldValue, const TextEditingValue(text: '10000')).text, '100,00');
      expect(formatter.formatEditUpdate(oldValue, const TextEditingValue(text: '100000')).text, '1.000,00');
    });
  });
}
