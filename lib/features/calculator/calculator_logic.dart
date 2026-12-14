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

  /// Computes termial (n?), sum from 1 to n (e.g. 10? = 55).
  static BigInt termial(int n) {
    if (n < 0) throw ArgumentError('Termial not defined for negative numbers');
    BigInt sum = BigInt.zero;
    for (int i = 1; i <= n; i++) {
      sum += BigInt.from(i);
    }
    return sum;
  }

  /// Evaluates math expressions securely, supporting +, -, ×, ÷, %, n!, and n?
  static String evaluate(String expression) {
    try {
      String cleanExpr = expression
          .replaceAll('×', '*')
          .replaceAll('÷', '/')
          .replaceAll(' ', '');

      if (cleanExpr.isEmpty) return '0';

      // Pre-process factorials (!) and termials (?) in the expression
      cleanExpr = _processFactorialsAndTermials(cleanExpr);

      // Handle percentage '%'
      if (cleanExpr.endsWith('%')) {
        final numStr = cleanExpr.substring(0, cleanExpr.length - 1);
        final val = double.tryParse(numStr);
        if (val != null) {
          return _formatResult(val / 100.0);
        }
      }

      final result = _evalSimple(cleanExpr);
      return _formatResult(result);
    } catch (e) {
      return 'Error';
    }
  }

  static String _processFactorialsAndTermials(String expr) {
    // Replace patterns like numbers followed by ! or ? with their evaluated BigInt values
    // e.g. 12! -> 479001600, 4! -> 24, 10? -> 55
    
    // Process factorials (!)
    final factorialRegex = RegExp(r'(\d+)!');
    expr = expr.replaceAllMapped(factorialRegex, (match) {
      final n = int.parse(match.group(1)!);
      return factorial(n).toString();
    });

    // Process termials (?)
    final termialRegex = RegExp(r'(\d+)\?');
    expr = expr.replaceAllMapped(termialRegex, (match) {
      final n = int.parse(match.group(1)!);
      return termial(n).toString();
    });

    return expr;
  }

  static double _evalSimple(String expr) {
    final parser = _ExpressionParser(expr);
    return parser.parse();
  }

  static String _formatResult(double val) {
    if (val.isNaN || val.isInfinite) return 'Error';
    if (val == val.roundToDouble() && val.abs() < 1e15) {
      return val.toInt().toString();
    }
    return val.toStringAsPrecision(10).replaceAll(RegExp(r'\.?0+$'), '');
  }
}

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
