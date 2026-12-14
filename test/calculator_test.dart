import 'package:flutter_test/flutter_test.dart';
import 'package:rubix/features/calculator/calculator_logic.dart';

void main() {
  group('CalculatorLogic Advanced Tests', () {
    test('Factorial calculation', () {
      expect(CalculatorLogic.factorial(0), BigInt.one);
      expect(CalculatorLogic.factorial(1), BigInt.one);
      expect(CalculatorLogic.factorial(5), BigInt.from(120));
    });

    test('Termial calculation (n?)', () {
      expect(CalculatorLogic.termial(1), BigInt.one);
      expect(CalculatorLogic.termial(5), BigInt.from(15));
      expect(CalculatorLogic.termial(10), BigInt.from(55));
    });

    test('Complex expression evaluation (factorials and termials)', () {
      expect(CalculatorLogic.evaluate('12! / 4!'), '19958400');
      expect(CalculatorLogic.evaluate('10? + 5!'), '175');
      expect(CalculatorLogic.evaluate('2+3*4'), '14');
    });

    test('Error handling', () {
      expect(CalculatorLogic.evaluate('10/0'), 'Error');
    });
  });
}
