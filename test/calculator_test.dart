import 'package:flutter_test/flutter_test.dart';
import 'package:rubix/features/calculator/calculator_logic.dart';

void main() {
  group('CalculatorLogic Tests', () {
    test('Factorial calculation', () {
      expect(CalculatorLogic.factorial(0), BigInt.one);
      expect(CalculatorLogic.factorial(1), BigInt.one);
      expect(CalculatorLogic.factorial(5), BigInt.from(120));
      expect(CalculatorLogic.factorial(10), BigInt.from(3628800));
    });

    test('Basic arithmetic evaluation', () {
      expect(CalculatorLogic.evaluate('2+3*4'), '14');
      expect(CalculatorLogic.evaluate('(2+3)*4'), '20');
      expect(CalculatorLogic.evaluate('10/2'), '5');
      expect(CalculatorLogic.evaluate('5!'), '120');
      expect(CalculatorLogic.evaluate('50%'), '0.5');
    });

    test('Error handling', () {
      expect(CalculatorLogic.evaluate('10/0'), 'Error');
      expect(CalculatorLogic.evaluate('invalid'), 'Error');
    });
  });
}
