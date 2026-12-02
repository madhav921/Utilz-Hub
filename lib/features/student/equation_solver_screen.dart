import 'package:flutter/material.dart';

import '../../core/logic/expression.dart';
import '../../core/logic/student_math.dart';
import '../../core/widgets/calculator_scaffold.dart';
import 'student_widgets.dart';

class EquationSolverScreen extends StatefulWidget {
  final Color categoryColor;
  const EquationSolverScreen({super.key, required this.categoryColor});

  @override
  State<EquationSolverScreen> createState() => _EquationSolverScreenState();
}

class _EquationSolverScreenState extends State<EquationSolverScreen> {
  int _mode = 0; // 0 quadratic, 2 = 2×2, 3 = 3×3
  final _q = List.generate(3, (_) => TextEditingController());
  final _l2 = List.generate(6, (_) => TextEditingController()); // a1 b1 c1 a2 b2 c2
  final _l3 = List.generate(12, (_) => TextEditingController());

  @override
  void dispose() {
    for (final c in [..._q, ..._l2, ..._l3]) {
      c.dispose();
    }
    super.dispose();
  }

  String _n(double v) => formatNumber(v, significant: 8);

  String _complex(double re, double im) {
    if (im == 0) return _n(re);
    final sign = im < 0 ? '−' : '+';
    return '${_n(re)} $sign ${_n(im.abs())}i';
  }

  // Returns (rows, exportData, message)
  (List<(String, String)>, Map<String, String>?, String?) _solve() {
    if (_mode == 0) {
      final a = parseNum(_q[0].text), b = parseNum(_q[1].text), c = parseNum(_q[2].text);
      if (a == null || b == null || c == null) return ([], null, 'Enter a, b and c for ax² + bx + c = 0');
      if (a == 0) {
        if (b == 0) return ([], null, 'a and b can’t both be 0');
        final x = -c / b;
        return ([('Linear root (a = 0)', 'x = ${_n(x)}')], {'Equation': '${_n(b)}x + ${_n(c)} = 0', 'x': _n(x)}, null);
      }
      final r = solveQuadratic(a, b, c)!;
      final x1 = _complex(r.root1Re, r.root1Im);
      final x2 = _complex(r.root2Re, r.root2Im);
      final kind = r.discriminant > 0
          ? 'Two real roots'
          : r.discriminant == 0
              ? 'One repeated real root'
              : 'Two complex roots';
      return (
        [
          ('Discriminant (b² − 4ac)', _n(r.discriminant)),
          ('Nature of roots', kind),
          ('x₁', x1),
          ('x₂', x2),
          ('Sum of roots (−b/a)', _n(-b / a)),
          ('Product of roots (c/a)', _n(c / a)),
          ('Vertex', '(${_n(r.vertexX)}, ${_n(r.vertexY)})'),
        ],
        {'Equation': '${_n(a)}x² + ${_n(b)}x + ${_n(c)} = 0', 'x₁': x1, 'x₂': x2},
        null,
      );
    }
    final n = _mode;
    final ctrls = n == 2 ? _l2 : _l3;
    final vals = ctrls.map((c) => parseNum(c.text)).toList();
    if (vals.any((v) => v == null)) return ([], null, 'Fill in every coefficient (use 0 where a term is missing).');
    final a = <List<double>>[];
    final b = <double>[];
    for (var i = 0; i < n; i++) {
      a.add([for (var j = 0; j < n; j++) vals[i * (n + 1) + j]!]);
      b.add(vals[i * (n + 1) + n]!);
    }
    final x = solveLinearSystem(a, b);
    if (x == null) {
      return ([], null, 'No unique solution — the equations are dependent or inconsistent.');
    }
    const names = ['x', 'y', 'z'];
    final det = matDeterminant(a)!;
    return (
      [for (var i = 0; i < n; i++) (names[i], _n(x[i])), ('Determinant', _n(det))],
      {for (var i = 0; i < n; i++) names[i]: _n(x[i])},
      null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.categoryColor;
    final (rows, data, msg) = _solve();
    return CalculatorScaffold(
      title: 'Equation Solver',
      accentColor: c,
      exportData: data,
      children: [
        ModePicker<int>(
          modes: const [(0, 'ax²+bx+c'), (2, '2 equations'), (3, '3 equations')],
          selected: _mode,
          onChanged: (m) => setState(() => _mode = m),
        ),
        const SizedBox(height: 16),
        if (_mode == 0) ...[
          Text('ax² + bx + c = 0', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Row(children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: NumField(
                  key: Key('quad_$i'),
                  controller: _q[i],
                  label: 'abc'[i],
                  signed: true,
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ]),
        ] else
          ..._linearInputs(_mode),
        const SizedBox(height: 16),
        if (msg != null) InlineMessage(msg) else ResultPanel(color: c, rows: rows),
      ],
    );
  }

  List<Widget> _linearInputs(int n) {
    final ctrls = n == 2 ? _l2 : _l3;
    const vars = ['x', 'y', 'z'];
    return [
      Text(n == 2 ? 'a₁x + b₁y = c₁\na₂x + b₂y = c₂' : 'a₁x + b₁y + c₁z = d₁  (×3)',
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      for (var i = 0; i < n; i++) ...[
        Row(children: [
          for (var j = 0; j <= n; j++) ...[
            if (j > 0) const SizedBox(width: 6),
            Expanded(
              child: NumField(
                key: Key('lin${n}_${i}_$j'),
                controller: ctrls[i * (n + 1) + j],
                label: j < n ? '${vars[j]}${i + 1}' : '= ${i + 1}',
                signed: true,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 8),
      ],
    ];
  }
}
