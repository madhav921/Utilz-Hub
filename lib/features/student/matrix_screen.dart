import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../core/logic/expression.dart';
import '../../core/logic/student_math.dart';
import '../../core/widgets/calculator_scaffold.dart';
import 'student_widgets.dart';

enum _Op { det, inverse, transpose, add, subtract, multiply, square }

class MatrixScreen extends StatefulWidget {
  final Color categoryColor;
  const MatrixScreen({super.key, required this.categoryColor});

  @override
  State<MatrixScreen> createState() => _MatrixScreenState();
}

class _MatrixScreenState extends State<MatrixScreen> {
  int _size = 2;
  _Op _op = _Op.det;
  final _a = List.generate(16, (_) => TextEditingController());
  final _b = List.generate(16, (_) => TextEditingController());

  bool get _needsB => _op == _Op.add || _op == _Op.subtract || _op == _Op.multiply;

  @override
  void dispose() {
    for (final c in [..._a, ..._b]) {
      c.dispose();
    }
    super.dispose();
  }

  Matrix? _read(List<TextEditingController> ctrls) {
    final m = <List<double>>[];
    for (var i = 0; i < _size; i++) {
      final row = <double>[];
      for (var j = 0; j < _size; j++) {
        final v = parseNum(ctrls[i * 4 + j].text);
        if (v == null) return null;
        row.add(v);
      }
      m.add(row);
    }
    return m;
  }

  String _n(double v) => formatNumber(v, significant: 6);

  String _matText(Matrix m) => m.map((r) => '[${r.map(_n).join(', ')}]').join(' ');

  @override
  Widget build(BuildContext context) {
    final c = widget.categoryColor;
    final a = _read(_a);
    final b = _needsB ? _read(_b) : null;

    String? message;
    Matrix? resultM;
    double? resultScalar;
    if (a == null || (_needsB && b == null)) {
      message = 'Fill every cell (use 0 for empty entries).';
    } else {
      switch (_op) {
        case _Op.det:
          resultScalar = matDeterminant(a);
        case _Op.inverse:
          resultM = matInverse(a);
          if (resultM == null) message = 'This matrix has no inverse (determinant is 0).';
        case _Op.transpose:
          resultM = matTranspose(a);
        case _Op.add:
          resultM = matAdd(a, b!);
        case _Op.subtract:
          resultM = matAdd(a, b!, subtract: true);
        case _Op.multiply:
          resultM = matMul(a, b!);
        case _Op.square:
          resultM = matMul(a, a);
      }
    }

    Map<String, String>? data;
    if (message == null && a != null) {
      data = {
        'A': _matText(a),
        if (b != null) 'B': _matText(b),
        'Operation': _label(_op),
        'Result': resultScalar != null ? _n(resultScalar) : _matText(resultM!),
      };
    }

    return CalculatorScaffold(
      title: 'Matrix Calculator',
      accentColor: c,
      exportData: data,
      children: [
        Row(
          children: [
            const Text('Size'),
            const SizedBox(width: 12),
            Expanded(
              child: ModePicker<int>(
                modes: const [(2, '2×2'), (3, '3×3'), (4, '4×4')],
                selected: _size,
                onChanged: (s) => setState(() => _size = s),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final op in _Op.values)
              ChoiceChip(
                label: Text(_label(op)),
                selected: _op == op,
                onSelected: (_) => setState(() => _op = op),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _grid('Matrix A', _a, 'a'),
        if (_needsB) ...[const SizedBox(height: 16), _grid('Matrix B', _b, 'b')],
        const SizedBox(height: 16),
        if (message != null)
          InlineMessage(message, error: a != null)
        else if (resultScalar != null)
          ResultPanel(headlineLabel: 'det(A)', headline: _n(resultScalar), color: c)
        else
          _matrixResult(resultM!, c),
      ],
    );
  }

  static String _label(_Op op) => switch (op) {
        _Op.det => 'det(A)',
        _Op.inverse => 'A⁻¹',
        _Op.transpose => 'Aᵀ',
        _Op.add => 'A + B',
        _Op.subtract => 'A − B',
        _Op.multiply => 'A × B',
        _Op.square => 'A²',
      };

  Widget _grid(String title, List<TextEditingController> ctrls, String prefix) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        for (var i = 0; i < _size; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                for (var j = 0; j < _size; j++) ...[
                  if (j > 0) const SizedBox(width: 6),
                  Expanded(
                    child: NumField(
                      key: Key('mat_${prefix}_${i}_$j'),
                      controller: ctrls[i * 4 + j],
                      label: '$prefix${i + 1}${j + 1}',
                      signed: true,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _matrixResult(Matrix m, Color c) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Result: ${_label(_op)}',
                style: TextStyle(fontWeight: FontWeight.w700, color: c)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Table(
                defaultColumnWidth: const IntrinsicColumnWidth(),
                children: [
                  for (final r in m)
                    TableRow(children: [
                      for (final v in r)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          child: SelectableText(_n(v),
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w600,
                                  fontFeatures: [FontFeature.tabularFigures()])),
                        ),
                    ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
