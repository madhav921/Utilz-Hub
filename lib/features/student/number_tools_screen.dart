import 'package:flutter/material.dart';

import '../../core/logic/student_math.dart';
import '../../core/widgets/calculator_scaffold.dart';
import 'student_widgets.dart';

class NumberToolsScreen extends StatefulWidget {
  final Color categoryColor;
  const NumberToolsScreen({super.key, required this.categoryColor});

  @override
  State<NumberToolsScreen> createState() => _NumberToolsScreenState();
}

class _NumberToolsScreenState extends State<NumberToolsScreen> {
  int _mode = 0; // 0 HCF/LCM, 1 prime, 2 nCr/nPr, 3 factorial
  final _list = TextEditingController();
  final _n = TextEditingController();
  final _r = TextEditingController();

  static const _maxPrimeInput = 1000000000000; // 10^12 keeps trial division instant
  static const _maxFactorial = 1000;

  @override
  void dispose() {
    _list.dispose();
    _n.dispose();
    _r.dispose();
    super.dispose();
  }

  String _big(BigInt v) {
    final s = v.toString();
    if (s.length <= 30) return s;
    return '${s.substring(0, 1)}.${s.substring(1, 10)} × 10^${s.length - 1}  (${s.length} digits)';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.categoryColor;
    final (rows, data, msg, headline, headLabel) = _compute();
    return CalculatorScaffold(
      title: 'HCF, LCM & Primes',
      accentColor: c,
      exportData: data,
      children: [
        ModePicker<int>(
          modes: const [(0, 'HCF & LCM'), (1, 'Prime check'), (2, 'nCr & nPr'), (3, 'n!')],
          selected: _mode,
          onChanged: (m) => setState(() => _mode = m),
        ),
        const SizedBox(height: 16),
        if (_mode == 0)
          TextField(
            key: const Key('hcf_input'),
            controller: _list,
            keyboardType: TextInputType.text,
            decoration: const InputDecoration(
              labelText: 'Whole numbers',
              hintText: 'e.g. 12, 18, 30',
            ),
            onChanged: (_) => setState(() {}),
          )
        else if (_mode == 2)
          Row(children: [
            Expanded(
              child: NumField(
                key: const Key('ncr_n'),
                controller: _n,
                label: 'n',
                decimal: false,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: NumField(
                key: const Key('ncr_r'),
                controller: _r,
                label: 'r',
                decimal: false,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ])
        else
          NumField(
            key: const Key('num_n'),
            controller: _n,
            label: _mode == 1 ? 'Number' : 'n (up to $_maxFactorial)',
            decimal: false,
            onChanged: (_) => setState(() {}),
          ),
        const SizedBox(height: 16),
        if (msg != null)
          InlineMessage(msg.$1, error: msg.$2)
        else
          ResultPanel(color: c, headline: headline, headlineLabel: headLabel, rows: rows),
      ],
    );
  }

  (List<(String, String)>, Map<String, String>?, (String, bool)?, String?, String?) _compute() {
    switch (_mode) {
      case 0:
        final parts = _list.text.split(RegExp(r'[\s,;]+')).where((p) => p.isNotEmpty).toList();
        if (parts.isEmpty) return ([], null, ('Enter two or more whole numbers.', false), null, null);
        final nums = <BigInt>[];
        for (final p in parts) {
          final v = BigInt.tryParse(p);
          if (v == null) return ([], null, ('“$p” is not a whole number.', true), null, null);
          nums.add(v);
        }
        if (nums.length < 2) return ([], null, ('Add at least one more number.', false), null, null);
        final r = hcfLcm(nums)!;
        return (
          [('HCF (GCD)', _big(r.hcf)), ('LCM', _big(r.lcm))],
          {'Numbers': nums.join(', '), 'HCF': r.hcf.toString(), 'LCM': r.lcm.toString()},
          null,
          null,
          null,
        );
      case 1:
        final n = int.tryParse(_n.text);
        if (n == null) return ([], null, ('Enter a whole number.', false), null, null);
        if (n > _maxPrimeInput) return ([], null, ('Please enter a number up to 10¹².', true), null, null);
        final prime = isPrime(n);
        final f = primeFactors(n);
        final d = n <= 10000000 ? divisors(n) : null;
        return (
          [
            if (n >= 2) ('Prime factors', prime ? '$n' : formatFactors(f)),
            if (d != null && n > 0)
              ('Divisors (${d.length})', d.length > 40 ? '${d.take(40).join(', ')} …' : d.join(', ')),
            if (n >= 2) ('Next prime', '${_nextPrime(n)}'),
          ],
          {'Number': '$n', 'Prime': prime ? 'Yes' : 'No', if (n >= 2) 'Factors': formatFactors(f)},
          null,
          prime ? 'Prime ✓' : 'Not prime',
          '$n is',
        );
      case 2:
        final n = int.tryParse(_n.text), r = int.tryParse(_r.text);
        if (n == null || r == null) return ([], null, ('Enter n and r (r ≤ n).', false), null, null);
        if (n > 5000) return ([], null, ('Please keep n ≤ 5000.', true), null, null);
        if (r > n) return ([], null, ('r can’t be larger than n.', true), null, null);
        final ncr = nCrBig(n, r), npr = nPrBig(n, r);
        return (
          [('nCr  (combinations)', _big(ncr)), ('nPr  (permutations)', _big(npr))],
          {'n': '$n', 'r': '$r', 'nCr': _big(ncr), 'nPr': _big(npr)},
          null,
          null,
          null,
        );
      default:
        final n = int.tryParse(_n.text);
        if (n == null) return ([], null, ('Enter n.', false), null, null);
        if (n > _maxFactorial) return ([], null, ('Please keep n ≤ $_maxFactorial.', true), null, null);
        final f = factorialBig(n);
        final s = f.toString();
        return (
          [
            ('Digits', '${s.length}'),
            if (s.length > 30) ('Exact value', s.length > 400 ? '${s.substring(0, 400)}…' : s),
          ],
          {'n': '$n', 'n!': _big(f)},
          null,
          _big(f),
          '$n! =',
        );
    }
  }

  int _nextPrime(int n) {
    var x = n + 1;
    while (!isPrime(x)) {
      x++;
    }
    return x;
  }
}
