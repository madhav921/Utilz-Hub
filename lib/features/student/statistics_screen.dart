import 'package:flutter/material.dart';

import '../../core/logic/expression.dart';
import '../../core/logic/student_math.dart';
import '../../core/widgets/calculator_scaffold.dart';
import 'student_widgets.dart';

class StatisticsScreen extends StatefulWidget {
  final Color categoryColor;
  const StatisticsScreen({super.key, required this.categoryColor});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  String _n(double v) => v.isNaN ? '—' : formatNumber(v, significant: 8);

  @override
  Widget build(BuildContext context) {
    final c = widget.categoryColor;
    final text = _input.text.trim();
    final values = text.isEmpty ? null : parseNumberList(text);
    final stats = values == null ? null : computeStats(values);

    Map<String, String>? data;
    Widget body;
    if (text.isEmpty) {
      body = const InlineMessage('Type or paste numbers separated by commas, spaces or new lines.');
    } else if (values == null) {
      body = const InlineMessage('Only numbers please — check for letters or stray symbols.', error: true);
    } else if (stats == null) {
      body = const InlineMessage('Enter at least one number.');
    } else {
      final s = stats;
      data = {
        'Data (n)': '${s.count}',
        'Mean': _n(s.mean),
        'Median': _n(s.median),
        'Std dev (sample)': _n(s.sampleSd),
      };
      final sortedPreview = s.sorted.length > 30
          ? '${s.sorted.take(30).map(_n).join(', ')} …'
          : s.sorted.map(_n).join(', ');
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ResultPanel(
            headlineLabel: 'Mean (average)',
            headline: _n(s.mean),
            color: c,
            rows: [
              ('Count (n)', '${s.count}'),
              ('Sum', _n(s.sum)),
              ('Median', _n(s.median)),
              ('Mode', s.modes.isEmpty ? 'No mode' : s.modes.map(_n).join(', ')),
              ('Minimum', _n(s.min)),
              ('Maximum', _n(s.max)),
              ('Range', _n(s.range)),
            ],
          ),
          const SizedBox(height: 12),
          ResultPanel(
            color: c,
            rows: [
              ('Std deviation (population σ)', _n(s.populationSd)),
              ('Std deviation (sample s)', _n(s.sampleSd)),
              ('Variance (population σ²)', _n(s.populationVariance)),
              ('Variance (sample s²)', _n(s.sampleVariance)),
              ('Q1 (lower quartile)', _n(s.q1)),
              ('Q3 (upper quartile)', _n(s.q3)),
              ('Interquartile range', _n(s.iqr)),
            ],
          ),
          const SizedBox(height: 12),
          Text('Sorted: $sortedPreview', style: Theme.of(context).textTheme.bodySmall),
        ],
      );
    }

    return CalculatorScaffold(
      title: 'Statistics',
      accentColor: c,
      exportData: data,
      children: [
        TextField(
          key: const Key('stats_input'),
          controller: _input,
          minLines: 3,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
          decoration: InputDecoration(
            labelText: 'Data values',
            hintText: 'e.g. 12, 15, 11, 18, 15, 20',
            alignLabelWithHint: true,
            suffixIcon: _input.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(_input.clear),
                  ),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        body,
      ],
    );
  }
}
