import 'dart:math' as math;

/// Thrown when an expression cannot be parsed or evaluated.
class ExpressionException implements Exception {
  final String message;
  const ExpressionException(this.message);
  @override
  String toString() => message;
}

/// Angle unit used by trigonometric functions.
enum AngleMode { degrees, radians }

/// A small, dependency-free math expression evaluator.
///
/// Supports:
///  * numbers (`12`, `3.5`, `.5`, `1.2E-3`)
///  * operators `+ - * / ^` (also `× ÷ −`), unary +/-, postfix `!` and `%`
///  * implicit multiplication: `2π`, `3(4+1)`, `(1+2)(3+4)`, `2sin(30)`, `2x`
///  * constants `π`/`pi`, `e`, and `Ans`
///  * functions: sin cos tan asin acos atan sinh cosh tanh asinh acosh atanh
///    ln log log2 sqrt √ cbrt abs exp floor ceil round sign
///    nCr(n,r) nPr(n,r) min(..) max(..) hypot(a,b) root(x,n) mod(a,b)
///  * named variables supplied through [variables].
class ExpressionEvaluator {
  final AngleMode angleMode;
  final Map<String, double> variables;

  ExpressionEvaluator({
    this.angleMode = AngleMode.degrees,
    Map<String, double>? variables,
  }) : variables = variables ?? const {};

  /// Names that are not free variables.
  static const Set<String> reservedNames = {
    'pi', 'π', 'e', 'ans',
    ..._unaryFunctions,
    ..._multiFunctions,
  };

  static const Set<String> _unaryFunctions = {
    'sin', 'cos', 'tan', 'asin', 'acos', 'atan',
    'sinh', 'cosh', 'tanh', 'asinh', 'acosh', 'atanh',
    'ln', 'log', 'log2', 'sqrt', '√', 'cbrt', 'abs', 'exp',
    'floor', 'ceil', 'round', 'sign',
  };

  static const Set<String> _multiFunctions = {
    'ncr', 'npr', 'min', 'max', 'hypot', 'root', 'mod',
  };

  late List<_Token> _tokens;
  int _pos = 0;

  /// Evaluates [input] and returns the numeric result.
  double evaluate(String input) {
    _tokens = _tokenize(input);
    _pos = 0;
    if (_tokens.isEmpty) throw const ExpressionException('Empty expression');
    final value = _parseExpression();
    if (_pos < _tokens.length) {
      throw ExpressionException('Unexpected "${_tokens[_pos].text}"');
    }
    if (value.isNaN) throw const ExpressionException('Math error');
    if (value.isInfinite) throw const ExpressionException('Result too large');
    return _clean(value);
  }

  /// Returns `null` instead of throwing.
  double? tryEvaluate(String input) {
    try {
      return evaluate(input);
    } catch (_) {
      return null;
    }
  }

  /// Returns the free variable names used in [input] (in order of appearance).
  static List<String> variablesIn(String input) {
    final tokens = _tokenize(input);
    final seen = <String>[];
    for (final t in tokens) {
      if (t.type != _T.ident) continue;
      final lower = t.text.toLowerCase();
      if (reservedNames.contains(lower) || t.text == 'π') continue;
      if (!seen.contains(t.text)) seen.add(t.text);
    }
    return seen;
  }

  static bool _isFunction(String name) =>
      _unaryFunctions.contains(name) || _multiFunctions.contains(name);

  // ── Tokenizer ────────────────────────────────────────────

  static List<_Token> _tokenize(String src) {
    final s = src
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll('–', '-')
        .replaceAll('²', '^2')
        .replaceAll('³', '^3');
    final out = <_Token>[];
    var i = 0;
    while (i < s.length) {
      final c = s[i];
      if (c.trim().isEmpty) {
        i++;
        continue;
      }
      if (_isDigit(c) || (c == '.' && i + 1 < s.length && _isDigit(s[i + 1]))) {
        final start = i;
        var dot = false;
        while (i < s.length && (_isDigit(s[i]) || (s[i] == '.' && !dot))) {
          if (s[i] == '.') dot = true;
          i++;
        }
        // exponent part: E or e followed by digits (with optional sign)
        if (i < s.length && (s[i] == 'E' || s[i] == 'e')) {
          var j = i + 1;
          if (j < s.length && (s[j] == '+' || s[j] == '-')) j++;
          if (j < s.length && _isDigit(s[j])) {
            // Only treat as exponent if "e" is not the start of an identifier
            // like "exp"; digits must follow immediately.
            i = j;
            while (i < s.length && _isDigit(s[i])) {
              i++;
            }
          }
        }
        final text = s.substring(start, i);
        final v = double.tryParse(text);
        if (v == null || (i < s.length && s[i] == '.')) {
          throw ExpressionException('Bad number "$text"');
        }
        out.add(_Token(_T.number, text, v));
        continue;
      }
      if (_isLetter(c)) {
        final start = i;
        while (i < s.length && (_isLetter(s[i]) || _isDigit(s[i]) || s[i] == '_')) {
          i++;
        }
        final word = s.substring(start, i);
        // "e2", "pi3", "Ans5" → constant followed by a number (implicit ×).
        final m = RegExp(r'^(e|pi|ans)(\d+(?:\.\d+)?)$', caseSensitive: false).firstMatch(word);
        if (m != null && (m.group(1) != 'E')) {
          out.add(_Token(_T.ident, m.group(1)!));
          out.add(_Token(_T.number, m.group(2)!, double.parse(m.group(2)!)));
        } else {
          out.add(_Token(_T.ident, word));
        }
        continue;
      }
      if (c == 'π') {
        out.add(_Token(_T.ident, 'π'));
        i++;
        continue;
      }
      if (c == '√') {
        out.add(_Token(_T.ident, '√'));
        i++;
        continue;
      }
      switch (c) {
        case '+':
        case '-':
        case '*':
        case '/':
        case '^':
          out.add(_Token(_T.op, c));
          break;
        case '!':
          out.add(_Token(_T.bang, c));
          break;
        case '%':
          out.add(_Token(_T.percent, c));
          break;
        case '(':
        case '[':
          out.add(_Token(_T.lparen, '('));
          break;
        case ')':
        case ']':
          out.add(_Token(_T.rparen, ')'));
          break;
        case ',':
        case ';':
          out.add(_Token(_T.comma, ','));
          break;
        default:
          throw ExpressionException('Unknown symbol "$c"');
      }
      i++;
    }
    return out;
  }

  static bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
  static bool _isLetter(String c) {
    final u = c.codeUnitAt(0);
    return (u >= 65 && u <= 90) || (u >= 97 && u <= 122) || c == '_' ||
        (u >= 0x0391 && u <= 0x03C9 && c != 'π'); // greek letters as variables
  }

  // ── Recursive-descent parser ─────────────────────────────
  // expression := term (('+'|'-') term)*
  // term       := unary (('*'|'/'|implicit) unary)*
  // unary      := ('+'|'-') unary | power
  // power      := postfix ('^' unary)?          (right associative)
  // postfix    := primary ('!'|'%')*

  _Token? get _peek => _pos < _tokens.length ? _tokens[_pos] : null;

  bool _isOp(String op) {
    final t = _peek;
    return t != null && t.type == _T.op && t.text == op;
  }

  double _parseExpression() {
    var left = _parseTerm();
    while (_isOp('+') || _isOp('-')) {
      final op = _tokens[_pos++].text;
      final right = _parseTerm();
      left = op == '+' ? left + right : left - right;
    }
    return left;
  }

  bool get _startsImplicitFactor {
    final t = _peek;
    if (t == null) return false;
    return t.type == _T.number || t.type == _T.ident || t.type == _T.lparen;
  }

  double _parseTerm() {
    var left = _parseUnary();
    while (true) {
      if (_isOp('*')) {
        _pos++;
        left *= _parseUnary();
      } else if (_isOp('/')) {
        _pos++;
        final right = _parseUnary();
        if (right == 0) throw const ExpressionException('Cannot divide by zero');
        left /= right;
      } else if (_startsImplicitFactor) {
        left *= _parsePower();
      } else {
        break;
      }
    }
    return left;
  }

  double _parseUnary() {
    if (_isOp('-')) {
      _pos++;
      return -_parseUnary();
    }
    if (_isOp('+')) {
      _pos++;
      return _parseUnary();
    }
    return _parsePower();
  }

  double _parsePower() {
    final base = _parsePostfix();
    if (_isOp('^')) {
      _pos++;
      final exponent = _parseUnary();
      return _pow(base, exponent);
    }
    return base;
  }

  double _parsePostfix() {
    var v = _parsePrimary();
    while (true) {
      final t = _peek;
      if (t == null) break;
      if (t.type == _T.bang) {
        _pos++;
        v = factorial(v);
      } else if (t.type == _T.percent) {
        _pos++;
        v = v / 100;
      } else {
        break;
      }
    }
    return v;
  }

  double _parsePrimary() {
    final t = _peek;
    if (t == null) throw const ExpressionException('Incomplete expression');
    switch (t.type) {
      case _T.number:
        _pos++;
        return t.value!;
      case _T.lparen:
        _pos++;
        final v = _parseExpression();
        // Be forgiving: allow a missing closing bracket at the very end.
        if (_peek?.type == _T.rparen) {
          _pos++;
        } else if (_peek != null) {
          throw const ExpressionException('Missing ")"');
        }
        return v;
      case _T.ident:
        _pos++;
        return _identifier(t.text);
      default:
        throw ExpressionException('Unexpected "${t.text}"');
    }
  }

  double _identifier(String name) {
    final lower = name.toLowerCase();
    final isCall = _peek?.type == _T.lparen;

    if (isCall && _isFunction(lower)) {
      _pos++; // (
      final args = <double>[];
      if (_peek?.type != _T.rparen) {
        args.add(_parseExpression());
        while (_peek?.type == _T.comma) {
          _pos++;
          args.add(_parseExpression());
        }
      }
      if (_peek?.type == _T.rparen) {
        _pos++;
      } else if (_peek != null) {
        throw const ExpressionException('Missing ")"');
      }
      return _call(lower, args);
    }

    // Function used without brackets, e.g. "sin 30" or "√9" → applies to next factor.
    if (_unaryFunctions.contains(lower) && !variables.containsKey(name)) {
      if (_peek == null) throw ExpressionException('$name needs a value');
      final arg = _parsePower();
      return _call(lower, [arg]);
    }

    if (variables.containsKey(name)) return variables[name]!;
    if (lower == 'pi' || name == 'π') return math.pi;
    if (name == 'e') return math.e;
    if (lower == 'ans') return variables['Ans'] ?? 0;
    throw ExpressionException('Unknown name "$name"');
  }

  double _toRad(double x) => angleMode == AngleMode.degrees ? x * math.pi / 180 : x;
  double _fromRad(double x) => angleMode == AngleMode.degrees ? x * 180 / math.pi : x;

  double _call(String f, List<double> a) {
    void need(int n) {
      if (a.length != n) {
        throw ExpressionException('$f() needs $n value${n == 1 ? '' : 's'}');
      }
    }

    switch (f) {
      case 'sin':
        need(1);
        return _trig(a[0], 0);
      case 'cos':
        need(1);
        return _trig(a[0], 1);
      case 'tan':
        need(1);
        return _trig(a[0], 2);
      case 'asin':
        need(1);
        if (a[0].abs() > 1) throw const ExpressionException('asin domain is -1..1');
        return _fromRad(math.asin(a[0]));
      case 'acos':
        need(1);
        if (a[0].abs() > 1) throw const ExpressionException('acos domain is -1..1');
        return _fromRad(math.acos(a[0]));
      case 'atan':
        need(1);
        return _fromRad(math.atan(a[0]));
      case 'sinh':
        need(1);
        return (math.exp(a[0]) - math.exp(-a[0])) / 2;
      case 'cosh':
        need(1);
        return (math.exp(a[0]) + math.exp(-a[0])) / 2;
      case 'tanh':
        need(1);
        final ep = math.exp(a[0]), em = math.exp(-a[0]);
        return (ep - em) / (ep + em);
      case 'asinh':
        need(1);
        return math.log(a[0] + math.sqrt(a[0] * a[0] + 1));
      case 'acosh':
        need(1);
        if (a[0] < 1) throw const ExpressionException('acosh needs x ≥ 1');
        return math.log(a[0] + math.sqrt(a[0] * a[0] - 1));
      case 'atanh':
        need(1);
        if (a[0].abs() >= 1) throw const ExpressionException('atanh needs |x| < 1');
        return 0.5 * math.log((1 + a[0]) / (1 - a[0]));
      case 'ln':
        need(1);
        if (a[0] <= 0) throw const ExpressionException('ln needs a positive value');
        return math.log(a[0]);
      case 'log':
        if (a.length == 2) {
          // log(x, base)
          if (a[0] <= 0 || a[1] <= 0 || a[1] == 1) {
            throw const ExpressionException('Invalid logarithm');
          }
          return math.log(a[0]) / math.log(a[1]);
        }
        need(1);
        if (a[0] <= 0) throw const ExpressionException('log needs a positive value');
        return math.log(a[0]) / math.ln10;
      case 'log2':
        need(1);
        if (a[0] <= 0) throw const ExpressionException('log2 needs a positive value');
        return math.log(a[0]) / math.ln2;
      case 'sqrt':
      case '√':
        need(1);
        if (a[0] < 0) throw const ExpressionException('√ of a negative number');
        return math.sqrt(a[0]);
      case 'cbrt':
        need(1);
        return a[0] < 0 ? -math.pow(-a[0], 1 / 3).toDouble() : math.pow(a[0], 1 / 3).toDouble();
      case 'abs':
        need(1);
        return a[0].abs();
      case 'exp':
        need(1);
        return math.exp(a[0]);
      case 'floor':
        need(1);
        return a[0].floorToDouble();
      case 'ceil':
        need(1);
        return a[0].ceilToDouble();
      case 'round':
        need(1);
        return a[0].roundToDouble();
      case 'sign':
        need(1);
        return a[0].sign;
      case 'ncr':
        need(2);
        return combinations(a[0], a[1]);
      case 'npr':
        need(2);
        return permutations(a[0], a[1]);
      case 'min':
        if (a.isEmpty) throw const ExpressionException('min() needs values');
        return a.reduce(math.min);
      case 'max':
        if (a.isEmpty) throw const ExpressionException('max() needs values');
        return a.reduce(math.max);
      case 'hypot':
        need(2);
        return math.sqrt(a[0] * a[0] + a[1] * a[1]);
      case 'root':
        need(2);
        if (a[1] == 0) throw const ExpressionException('0th root is undefined');
        if (a[0] < 0) {
          final n = a[1];
          if (n == n.roundToDouble() && n.round().isOdd) {
            return -math.pow(-a[0], 1 / n).toDouble();
          }
          throw const ExpressionException('Even root of a negative number');
        }
        return math.pow(a[0], 1 / a[1]).toDouble();
      case 'mod':
        need(2);
        if (a[1] == 0) throw const ExpressionException('mod by zero');
        return a[0] - a[1] * (a[0] / a[1]).floorToDouble();
    }
    throw ExpressionException('Unknown function "$f"');
  }

  /// kind: 0 = sin, 1 = cos, 2 = tan. Returns exact values at multiples of 90°.
  double _trig(double x, int kind) {
    final rad = _toRad(x);
    // Exact handling of quarter turns to avoid 1.2e-16 style noise.
    final quarter = rad / (math.pi / 2);
    if ((quarter - quarter.roundToDouble()).abs() < 1e-12) {
      final q = ((quarter.round() % 4) + 4) % 4;
      const sinQ = [0.0, 1.0, 0.0, -1.0];
      const cosQ = [1.0, 0.0, -1.0, 0.0];
      if (kind == 0) return sinQ[q];
      if (kind == 1) return cosQ[q];
      if (cosQ[q] == 0) throw const ExpressionException('tan is undefined here');
      return sinQ[q] / cosQ[q];
    }
    switch (kind) {
      case 0:
        return math.sin(rad);
      case 1:
        return math.cos(rad);
      default:
        return math.tan(rad);
    }
  }

  static double _pow(double base, double exponent) {
    if (base < 0 && exponent != exponent.roundToDouble()) {
      // Allow odd roots of negatives, e.g. (-8)^(1/3)
      final inv = 1 / exponent;
      if ((inv - inv.roundToDouble()).abs() < 1e-9 && inv.round().isOdd) {
        return -math.pow(-base, exponent).toDouble();
      }
      throw const ExpressionException('Negative base with fractional power');
    }
    if (base == 0 && exponent < 0) {
      throw const ExpressionException('Cannot divide by zero');
    }
    return math.pow(base, exponent).toDouble();
  }

  /// n! for non-negative integers (≤ 170), Γ(n+1) is not supported.
  static double factorial(double n) {
    if (n < 0 || n != n.roundToDouble()) {
      throw const ExpressionException('Factorial needs a whole number ≥ 0');
    }
    if (n > 170) throw const ExpressionException('Result too large');
    var r = 1.0;
    for (var i = 2; i <= n; i++) {
      r *= i;
    }
    return r;
  }

  static double combinations(double n, double r) {
    _checkNR(n, r);
    var k = r;
    if (k > n - k) k = n - k;
    var result = 1.0;
    for (var i = 1; i <= k; i++) {
      result = result * (n - k + i) / i;
    }
    return result.roundToDouble();
  }

  static double permutations(double n, double r) {
    _checkNR(n, r);
    var result = 1.0;
    for (var i = 0; i < r; i++) {
      result *= (n - i);
    }
    return result;
  }

  static void _checkNR(double n, double r) {
    if (n < 0 || r < 0 || n != n.roundToDouble() || r != r.roundToDouble()) {
      throw const ExpressionException('n and r must be whole numbers ≥ 0');
    }
    if (r > n) throw const ExpressionException('r cannot be larger than n');
  }

  /// Removes floating point noise such as 0.30000000000000004.
  static double _clean(double v) {
    if (v == 0) return 0; // also normalises -0.0
    if (v.abs() < 1e-15) return 0;
    final mag = (math.log(v.abs()) / math.ln10).floor();
    final digits = 14 - mag;
    if (digits > 0 && digits <= 20) {
      final f = math.pow(10, digits).toDouble();
      final r = (v * f).roundToDouble() / f;
      if (r.isFinite) return r;
    }
    return v;
  }
}

enum _T { number, ident, op, lparen, rparen, comma, bang, percent }

class _Token {
  final _T type;
  final String text;
  final double? value;
  const _Token(this.type, this.text, [this.value]);
}

/// Formats a calculator result for display (up to [significant] digits,
/// scientific notation for very large / very small magnitudes).
String formatNumber(double v, {int significant = 10}) {
  if (v.isNaN) return 'Error';
  if (v.isInfinite) return v > 0 ? '∞' : '-∞';
  if (v == 0) return '0';
  final abs = v.abs();
  if (abs >= 1e12 || abs < 1e-6) {
    var s = v.toStringAsExponential(significant - 1);
    // trim mantissa zeros: 1.230000000e+5 -> 1.23e+5
    final parts = s.split('e');
    var mant = parts[0];
    if (mant.contains('.')) {
      mant = mant.replaceAll(RegExp(r'0+$'), '');
      if (mant.endsWith('.')) mant = mant.substring(0, mant.length - 1);
    }
    final exp = parts[1].replaceFirst('+', '');
    return '${mant}E$exp';
  }
  var s = v.toStringAsPrecision(significant);
  if (s.contains('e')) {
    // toStringAsPrecision may still return exponent form for mid ranges
    s = v.toStringAsFixed(math.max(0, significant - 1 - (math.log(abs) / math.ln10).floor()));
  }
  if (s.contains('.')) {
    s = s.replaceAll(RegExp(r'0+$'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  return s;
}
