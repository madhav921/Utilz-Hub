import 'package:flutter/material.dart';

import '../../core/logic/student_math.dart';
import '../../core/widgets/calculator_scaffold.dart';
import 'student_widgets.dart';

class MarksGradesScreen extends StatefulWidget {
  final Color categoryColor;
  const MarksGradesScreen({super.key, required this.categoryColor});

  @override
  State<MarksGradesScreen> createState() => _MarksGradesScreenState();
}

class _Row {
  final name = TextEditingController();
  final got = TextEditingController();
  final max = TextEditingController(text: '100');
  void dispose() {
    name.dispose();
    got.dispose();
    max.dispose();
  }
}

class _MarksGradesScreenState extends State<MarksGradesScreen> {
  int _mode = 0;
  final List<_Row> _rows = [_Row(), _Row(), _Row()];

  final _current = TextEditingController();
  final _weight = TextEditingController(text: '40');
  final _target = TextEditingController();
  final _finalMax = TextEditingController(text: '100');

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    _current.dispose();
    _weight.dispose();
    _target.dispose();
    _finalMax.dispose();
    super.dispose();
  }

  // ── Mode 0: marks → percentage ─────────────────────────────
  ({double got, double max, int counted, String? error}) get _totals {
    double got = 0, max = 0;
    var counted = 0;
    for (final r in _rows) {
      final g = parseNum(r.got.text);
      final m = parseNum(r.max.text);
      if (g == null) continue;
      if (m == null || m <= 0) return (got: 0, max: 0, counted: 0, error: 'Max marks must be more than 0');
      if (g > m) {
        final label = r.name.text.trim().isEmpty ? 'A subject' : r.name.text.trim();
        return (got: 0, max: 0, counted: 0, error: '$label: marks are more than the maximum');
      }
      got += g;
      max += m;
      counted++;
    }
    return (got: got, max: max, counted: counted, error: null);
  }

  // ── Mode 1: required final score ──────────────────────────
  double? get _required {
    final cur = parseNum(_current.text);
    final w = parseNum(_weight.text);
    final t = parseNum(_target.text);
    if (cur == null || w == null || t == null || w <= 0 || w > 100) return null;
    return requiredScore(currentPercent: cur, remainingWeight: w, targetOverall: t);
  }

  Map<String, String>? get _exportData {
    if (_mode == 0) {
      final t = _totals;
      if (t.error != null || t.counted == 0) return null;
      final pct = t.got / t.max * 100;
      final g = gradeFor10Point(pct);
      return {
        'Marks': '${fmt(t.got, dp: 2)} / ${fmt(t.max, dp: 2)}',
        'Percentage': '${pct.toStringAsFixed(2)}%',
        'Grade (10-pt)': '${g.letter} (${g.point})',
      };
    }
    final r = _required;
    if (r == null) return null;
    return {
      'Current': '${_current.text}%',
      'Final weight': '${_weight.text}%',
      'Target': '${_target.text}%',
      'Needed in final': '${r.toStringAsFixed(1)}%',
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.categoryColor;
    return CalculatorScaffold(
      title: 'Marks & Grades',
      accentColor: c,
      exportData: _exportData,
      children: [
        ModePicker<int>(
          modes: const [(0, 'Marks → %'), (1, 'Score needed in final')],
          selected: _mode,
          onChanged: (m) => setState(() => _mode = m),
        ),
        const SizedBox(height: 16),
        if (_mode == 0) ..._marksMode(c) else ..._finalMode(c),
      ],
    );
  }

  List<Widget> _marksMode(Color c) {
    final t = _totals;
    Widget result;
    if (t.error != null) {
      result = InlineMessage(t.error!, error: true);
    } else if (t.counted == 0) {
      result = const InlineMessage('Enter the marks you got in each subject.');
    } else {
      final pct = t.got / t.max * 100;
      final g = gradeFor10Point(pct);
      result = ResultPanel(
        headlineLabel: 'Percentage',
        headline: '${pct.toStringAsFixed(2)}%',
        color: c,
        rows: [
          ('Total marks', '${fmt(t.got, dp: 2)} / ${fmt(t.max, dp: 2)}'),
          ('Subjects counted', '${t.counted}'),
          ('Grade (10-point scale)', '${g.letter}  ·  ${g.point} points'),
        ],
        footer: Text(
          'Grade bands: O ≥90, A+ ≥80, A ≥70, B+ ≥60, B ≥50, C ≥45, P ≥40. '
          'Your board or university may use a different scale.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }

    return [
      for (var i = 0; i < _rows.length; i++) ...[
        Row(
          children: [
            Expanded(
              flex: 5,
              child: TextField(
                controller: _rows[i].name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: 'Subject ${i + 1}'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: NumField(
                key: Key('marks_got_$i'),
                controller: _rows[i].got,
                label: 'Marks',
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: NumField(
                controller: _rows[i].max,
                label: 'Out of',
                onChanged: (_) => setState(() {}),
              ),
            ),
            IconButton(
              tooltip: 'Remove',
              onPressed: _rows.length <= 1
                  ? null
                  : () => setState(() => _rows.removeAt(i).dispose()),
              icon: const Icon(Icons.remove_circle_outline),
            ),
          ],
        ),
        const SizedBox(height: 8),
      ],
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _rows.length >= 15 ? null : () => setState(() => _rows.add(_Row())),
          icon: const Icon(Icons.add),
          label: const Text('Add subject'),
        ),
      ),
      const SizedBox(height: 8),
      result,
    ];
  }

  List<Widget> _finalMode(Color c) {
    final r = _required;
    final finalMax = parseNum(_finalMax.text);
    Widget result;
    if (r == null) {
      result = const InlineMessage(
          'Example: you have 70% so far, the final exam is worth 40% of the grade, '
          'and you want 80% overall.');
    } else {
      final String verdict;
      final Color color;
      if (r > 100) {
        verdict = 'Not reachable — even 100% in the final gives '
            '${(parseNum(_current.text)! * (1 - parseNum(_weight.text)! / 100) + parseNum(_weight.text)!).toStringAsFixed(1)}% overall.';
        color = const Color(0xFFDC2626);
      } else if (r <= 0) {
        verdict = 'Already secured — you reach the target even with 0 in the final.';
        color = const Color(0xFF16A34A);
      } else {
        verdict = 'You need at least ${r.toStringAsFixed(1)}% in the final.';
        color = c;
      }
      result = ResultPanel(
        headlineLabel: 'Needed in the final',
        headline: '${r.clamp(0, 999).toStringAsFixed(1)}%',
        color: color,
        rows: [
          if (finalMax != null && finalMax > 0 && r > 0 && r <= 100)
            ('Marks needed (out of ${fmt(finalMax)})', fmt((r / 100 * finalMax), dp: 1)),
        ],
        footer: Text(verdict, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      );
    }
    return [
      NumField(
        key: const Key('final_current'),
        controller: _current,
        label: 'Your score so far',
        suffix: '%',
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      NumField(
        controller: _weight,
        label: 'Weight of the final exam',
        suffix: '%',
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      NumField(
        key: const Key('final_target'),
        controller: _target,
        label: 'Overall score you want',
        suffix: '%',
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      NumField(
        controller: _finalMax,
        label: 'Final exam out of (optional)',
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 16),
      result,
    ];
  }
}
