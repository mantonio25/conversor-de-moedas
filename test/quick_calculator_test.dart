import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:conversor_de_moedas/widgets/quick_calculator.dart';

void main() {
  testWidgets('Calculadora realiza soma simples 2 + 3 = 5', (WidgetTester tester) async {
    double? appliedValue;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuickCalculator(
            onApplyToConverter: (val) {
              appliedValue = val;
            },
          ),
        ),
      ),
    );

    // Clica no dígito '2'
    await tester.tap(find.text('2'));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);

    // Clica no operador '+'
    await tester.tap(find.text('+'));
    await tester.pump();

    // Clica no dígito '3'
    await tester.tap(find.text('3'));
    await tester.pump();

    // Clica no '='
    await tester.tap(find.text('='));
    await tester.pump();

    // O display deve exibir '5'
    expect(find.text('5'), findsOneWidget);

    // Clica em 'Aplicar valor na conversão'
    await tester.tap(find.text('Aplicar valor na conversão'));
    await tester.pump();

    expect(appliedValue, 5.0);
  });
}
