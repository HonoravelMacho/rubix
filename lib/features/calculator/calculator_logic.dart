import 'dart:math';

class CalculatorLogic {
  /// Computes BigInt factorial (n!) safely for large numbers.
  static BigInt factorial(int n) {
    if (n < 0) throw ArgumentError('Factorial not defined for negative numbers');
    if (n == 0 || n == 1) return BigInt.one;
    BigInt result = BigInt.one;
    for (int i = 2; i <= n; i++) {
      result *= BigInt.from(i);
    }
    return result;
  }

  /// Evaluates simple math expressions safely.
  /// Supports +, -, ×, ÷, %, and n!
  static String evaluate(String expression) {
    try {
      // Clean up expression symbols
      String cleanExpr = expression
          .replaceAll('×', '*')
          .replaceAll('÷', '/')
          .replaceAll(' ', '');

      if (cleanExpr.isEmpty) return '0';

      // Handle factorial '!'
      if (cleanExpr.endsWith('!')) {
        final numStr = cleanExpr.substring(0, cleanExpr.length - 1);
        final n = int.tryParse(numStr);
        if (n != null && n >= 0 && n <= 200) {
          return factorial(n).toString();
        } else {
          return 'Error';
        }
      }

      // Handle percentage '%'
      if (cleanExpr.endsWith('%')) {
        final numStr = cleanExpr.substring(0, cleanExpr.length - 1);
        final val = double.tryParse(numStr);
        if (val != null) {
          final res = val / 100.0;
          return _formatResult(res);
        }
      }

      // Basic arithmetic evaluation using a simple parser or double evaluation
      final result = _evalSimple(cleanExpr);
      return _formatResult(result);
    } catch (e) {
      return 'Error';
    }
  }

  static double _evalSimple(String expr) {
    // Replace division by zero check or use basic expression evaluation
    // For robust implementation without external heavy parser, we evaluate using basic precedence
    try {
      // Evaluate using dart compilation via Expando or simple tokenizer if needed,
      // but since Dart doesn't have eval(), we implement a lightweight recursive descent parser.
      final parser = _ExpressionParser(expr);
      return parser.parse();
    } catch (e) {
      throw FormatException('Invalid expression');
    }
  }

  static String _formatResult(double val) {
    if (val.isNaN || val.isInfinite) return 'Error';
    if (val == val.roundToDouble() && val.abs() < 1e15) {
      return val.toInt().toString();
    }
    // Limit decimal precision
    return val.toStringAsPrecision(10).replaceAll(RegExp(r'\.?0+$'), '');
  }
}

/// Lightweight recursive descent expression parser for calculator
class _ExpressionParser {
  final String _text;
  int _pos = 0;

  _ExpressionParser(this._text);

  double parse() {
    final result = _parseExpression();
    if (_pos < _text.length) {
      throw FormatException('Unexpected character at $_pos');
    }
    return result;
  }

  double _parseExpression() {
    double value = _parseTerm();
    while (_pos < _text.length) {
      final char = _text[_pos];
      if (char == '+') {
        _pos++;
        value += _parseTerm();
      } else if (char == '-') {
        _pos++;
        value -= _parseTerm();
      } else {
        break;
      }
    }
    return value;
  }

  double _parseTerm() {
    double value = _parseFactor();
    while (_pos < _text.length) {
      final char = _text[_pos];
      if (char == '*') {
        _pos++;
        value *= _parseFactor();
      } else if (char == '/') {
        _pos++;
        final denominator = _parseFactor();
        if (denominator == 0) throw UnsupportedError('Division by zero');
        value /= denominator;
      } else {
        break;
      }
    }
    return value;
  }

  double _parseFactor() {
    if (_pos >= _text.length) throw FormatException('Unexpected end of expression');

    if (_text[_pos] == '-') {
      _pos++;
      return -_parseFactor();
    }
    if (_text[_pos] == '+') {
      _pos++;
      return _parseFactor();
    }

    if (_text[_pos] == '(') {
      _pos++;
      final value = _parseExpression();
      if (_pos >= _text.length || _text[_pos] != ')') {
        throw FormatException('Missing closing parenthesis');
      }
      _pos++;
      return value;
    }

    // Parse number
    int start = _pos;
    while (_pos < _text.length &&
        ((_text[_pos].codeUnitAt(0) >= 48 && _text[_pos].codeUnitAt(0) <= 57) ||
            _text[_pos] == '.')) {
      _pos++;
    }

    if (start == _pos) {
      throw FormatException('Expected number at $_pos');
    }

    return double.parse(_text.substring(start, _pos));
  }
}
