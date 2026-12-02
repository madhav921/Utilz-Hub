import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/settings_controller.dart';
import '../../core/logic/expression.dart';
import '../../core/services/history_service.dart';
import '../../core/widgets/history_sheet.dart';

/// Scientific calculator with live preview, DEG/RAD, Ans and history.
///
/// Used both as a bottom-navigation tab ([embedded] = true) and as a
/// stand-alone tool screen.
class ScientificCalculatorScreen extends StatefulWidget {
  final bool embedded;
  const ScientificCalculatorScreen({super.key, this.embedded = false});

  static const toolId = 'scientific_calculator';
  static const toolName = 'Scientific Calculator';

  @override
  State<ScientificCalculatorScreen> createState() => _ScientificCalculatorScreenState();
}

class _ScientificCalculatorScreenState extends State<ScientificCalculatorScreen> {
  /// Expression stored as pieces so ⌫ removes "sin(" in one go.
  final List<String> _pieces = [];
  String _result = '';
  String? _error;
  bool _justEvaluated = false;
  bool _second = false;
  double _ans = 0;

  String get _expr => _pieces.join();

  SettingsController get _settings => SettingsScope.read(context);

  ExpressionEvaluator _evaluator(AngleMode mode) =>
      ExpressionEvaluator(angleMode: mode, variables: {'Ans': _ans});

  // ── Input handling ─────────────────────────────────────────

  static const _operators = {'+', '−', '×', '÷', '^'};

  void _press(String piece) {
    if (_settings.haptics) HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      if (_justEvaluated) {
        _justEvaluated = false;
        final continues = _operators.contains(piece) || piece == '!' || piece == '%' ||
            piece == '²' || piece == '³';
        _pieces.clear();
        if (continues) _pieces.add('Ans');
      }
      if (_pieces.length >= 200) return;
      _pieces.add(piece);
      _second = false;
    });
  }

  void _backspace() {
    if (_settings.haptics) HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      if (_justEvaluated) {
        _justEvaluated = false;
        return;
      }
      if (_pieces.isNotEmpty) _pieces.removeLast();
    });
  }

  void _clear() {
    if (_settings.haptics) HapticFeedback.lightImpact();
    setState(() {
      _pieces.clear();
      _result = '';
      _error = null;
      _justEvaluated = false;
    });
  }

  void _equals() {
    if (_pieces.isEmpty) return;
    if (_settings.haptics) HapticFeedback.lightImpact();
    final expr = _expr;
    try {
      final v = _evaluator(_settings.angleMode).evaluate(expr);
      final shown = formatNumber(v);
      setState(() {
        _ans = v;
        _result = shown;
        _error = null;
        _justEvaluated = true;
      });
      HistoryService.record(
        toolId: ScientificCalculatorScreen.toolId,
        toolName: ScientificCalculatorScreen.toolName,
        data: {
          'Expression': expr,
          'Result': shown,
          'Mode': _settings.angleMode == AngleMode.degrees ? 'DEG' : 'RAD',
        },
      );
    } on ExpressionException catch (e) {
      setState(() => _error = e.message);
    }
  }

  void _restore(HistoryEntry e) {
    final expr = e.data['Expression'];
    if (expr == null) return;
    setState(() {
      _pieces
        ..clear()
        ..addAll(expr.split(''));
      _justEvaluated = false;
      _error = null;
      _result = '';
    });
  }

  String? _preview(AngleMode mode) {
    if (_pieces.isEmpty || _justEvaluated) return null;
    final v = _evaluator(mode).tryEvaluate(_expr);
    if (v == null) return null;
    final s = formatNumber(v);
    return s == _expr ? null : s;
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied $text'), duration: const Duration(seconds: 1)),
    );
  }

  // ── UI ─────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final mode = settings.angleMode;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final preview = _preview(mode);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calculator'),
        actions: [
          TextButton(
            key: const Key('angle_toggle'),
            onPressed: () => settings.setAngleMode(
                mode == AngleMode.degrees ? AngleMode.radians : AngleMode.degrees),
            child: Text(mode == AngleMode.degrees ? 'DEG' : 'RAD',
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          IconButton(
            tooltip: 'History',
            icon: const Icon(Icons.history),
            onPressed: () => showToolHistory(
              context,
              toolId: ScientificCalculatorScreen.toolId,
              toolName: 'Calculator',
              onPick: _restore,
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // ── Display ─────────────────────────────────────
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        reverse: true,
                        child: Text(
                          _pieces.isEmpty ? '0' : _expr,
                          key: const Key('calc_expression'),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: _justEvaluated ? 22 : (_expr.length > 18 ? 26 : 34),
                            color: _justEvaluated ? cs.onSurfaceVariant : cs.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onLongPress: _result.isEmpty ? null : () => _copy(_result),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          _error ?? (_justEvaluated ? '= $_result' : (preview ?? ' ')),
                          key: const Key('calc_result'),
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: _justEvaluated ? 44 : 22,
                            fontWeight: _justEvaluated ? FontWeight.w800 : FontWeight.w500,
                            color: _error != null
                                ? cs.error
                                : (_justEvaluated ? cs.primary : cs.onSurfaceVariant),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // ── Keypad ──────────────────────────────────────
            Expanded(
              flex: 7,
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark
                      ? const Color(0xFF1B1E26)
                      : const Color(0xFFEEEFF5),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(children: _keypadRows(cs)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _keypadRows(ColorScheme cs) {
    final s = _second;
    _K k(String label, VoidCallback onTap, {_Kind kind = _Kind.sci, String? key}) =>
        _K(label, onTap, kind, key ?? label);

    final sci = <List<_K>>[
      [
        k('2nd', () => setState(() => _second = !_second), kind: s ? _Kind.active : _Kind.sci),
        k(s ? 'abs' : '(', () => _press(s ? 'abs(' : '('), key: s ? 'abs' : 'lparen'),
        k(s ? ',' : ')', () => _press(s ? ',' : ')'), key: s ? 'comma' : 'rparen'),
        k(s ? '%' : 'x!', () => _press(s ? '%' : '!'), key: s ? 'percent' : 'fact'),
        k(s ? 'nPr' : 'nCr', () => _press(s ? 'nPr(' : 'nCr('), key: s ? 'npr' : 'ncr'),
      ],
      [
        k(s ? 'sin⁻¹' : 'sin', () => _press(s ? 'asin(' : 'sin(')),
        k(s ? 'cos⁻¹' : 'cos', () => _press(s ? 'acos(' : 'cos(')),
        k(s ? 'tan⁻¹' : 'tan', () => _press(s ? 'atan(' : 'tan(')),
        k(s ? 'eˣ' : 'ln', () => _press(s ? 'e^(' : 'ln(')),
        k(s ? '10ˣ' : 'log', () => _press(s ? '10^(' : 'log(')),
      ],
      [
        k(s ? '∛' : '√', () => _press(s ? 'cbrt(' : '√(')),
        k(s ? 'x³' : 'x²', () => _press(s ? '³' : '²')),
        k(s ? 'ʸ√x' : 'xʸ', () => _press(s ? 'root(' : '^'), key: s ? 'yroot' : 'pow'),
        k('π', () => _press('π')),
        k(s ? '1/x' : 'e', () => _press(s ? '^(-1)' : 'e'), key: s ? 'inv' : 'const_e'),
      ],
    ];
    final num = <List<_K>>[
      [
        k('7', () => _press('7'), kind: _Kind.num),
        k('8', () => _press('8'), kind: _Kind.num),
        k('9', () => _press('9'), kind: _Kind.num),
        k('⌫', _backspace, kind: _Kind.fn, key: 'del'),
        k('AC', _clear, kind: _Kind.fn, key: 'ac'),
      ],
      [
        k('4', () => _press('4'), kind: _Kind.num),
        k('5', () => _press('5'), kind: _Kind.num),
        k('6', () => _press('6'), kind: _Kind.num),
        k('×', () => _press('×'), kind: _Kind.op, key: 'mul'),
        k('÷', () => _press('÷'), kind: _Kind.op, key: 'div'),
      ],
      [
        k('1', () => _press('1'), kind: _Kind.num),
        k('2', () => _press('2'), kind: _Kind.num),
        k('3', () => _press('3'), kind: _Kind.num),
        k('+', () => _press('+'), kind: _Kind.op, key: 'add'),
        k('−', () => _press('−'), kind: _Kind.op, key: 'sub'),
      ],
      [
        k('0', () => _press('0'), kind: _Kind.num),
        k('.', () => _press('.'), kind: _Kind.num, key: 'dot'),
        k('×10ˣ', () => _press('E'), kind: _Kind.num, key: 'exp10'),
        k('Ans', () => _press('Ans'), kind: _Kind.num, key: 'ans'),
        k('=', _equals, kind: _Kind.equals, key: 'equals'),
      ],
    ];

    Widget row(List<_K> keys, int flex) => Expanded(
          flex: flex,
          child: Row(
            children: [
              for (final key in keys)
                Expanded(child: _KeyButton(spec: key, scheme: cs)),
            ],
          ),
        );

    return [
      for (final r in sci) row(r, 4),
      const SizedBox(height: 4),
      for (final r in num) row(r, 5),
    ];
  }
}

enum _Kind { sci, num, op, fn, equals, active }

class _K {
  final String label;
  final VoidCallback onTap;
  final _Kind kind;
  final String id;
  const _K(this.label, this.onTap, this.kind, this.id);
}

class _KeyButton extends StatelessWidget {
  final _K spec;
  final ColorScheme scheme;
  const _KeyButton({required this.spec, required this.scheme});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (bg, fg) = switch (spec.kind) {
      _Kind.num => (dark ? const Color(0xFF2A2E39) : Colors.white, scheme.onSurface),
      _Kind.sci => (Colors.transparent, scheme.onSurface),
      _Kind.op => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      _Kind.fn => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      _Kind.equals => (scheme.primary, scheme.onPrimary),
      _Kind.active => (scheme.primaryContainer, scheme.onPrimaryContainer),
    };
    final isSci = spec.kind == _Kind.sci || spec.kind == _Kind.active;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(isSci ? 10 : 14),
        child: InkWell(
          key: Key('key_${spec.id}'),
          borderRadius: BorderRadius.circular(isSci ? 10 : 14),
          onTap: spec.onTap,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  spec.label,
                  style: TextStyle(
                    fontSize: isSci ? 16 : 24,
                    fontWeight: isSci ? FontWeight.w500 : FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
