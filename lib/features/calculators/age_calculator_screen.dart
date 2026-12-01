import 'package:flutter/material.dart';
import '../../core/widgets/calculator_scaffold.dart';

class AgeCalculatorScreen extends StatefulWidget {
  final Color categoryColor;

  const AgeCalculatorScreen({super.key, required this.categoryColor});

  @override
  State<AgeCalculatorScreen> createState() => _AgeCalculatorScreenState();
}

class _AgeCalculatorScreenState extends State<AgeCalculatorScreen> {
  DateTime _birthDate = DateTime(2000, 1, 1);
  DateTime _currentDate = DateTime.now();

  Duration get _ageDuration {
    final from = DateTime.utc(_birthDate.year, _birthDate.month, _birthDate.day);
    final to = DateTime.utc(_currentDate.year, _currentDate.month, _currentDate.day);
    return to.isBefore(from) ? Duration.zero : to.difference(from);
  }

  /// Calendar-accurate years / months / days (handles month lengths & leap years).
  ({int y, int m, int d}) get _diff {
    final from = DateTime(_birthDate.year, _birthDate.month, _birthDate.day);
    final to = DateTime(_currentDate.year, _currentDate.month, _currentDate.day);
    if (to.isBefore(from)) return (y: 0, m: 0, d: 0);
    var y = to.year - from.year;
    var m = to.month - from.month;
    var d = to.day - from.day;
    if (d < 0) {
      m -= 1;
      d += DateTime(to.year, to.month, 0).day; // days in the previous month
    }
    if (m < 0) {
      y -= 1;
      m += 12;
    }
    return (y: y, m: m, d: d);
  }

  int get _years => _diff.y;
  int get _months => _diff.m;
  int get _days => _diff.d;

  Map<String, String> get _exportData => {
        'Date of birth': '${_birthDate.day}/${_birthDate.month}/${_birthDate.year}',
        'As on': '${_currentDate.day}/${_currentDate.month}/${_currentDate.year}',
        'Age': '$_years years, $_months months, $_days days',
        'Total days': '${_ageDuration.inDays}',
      };

  @override
  Widget build(BuildContext context) {
    return CalculatorScaffold(
      title: 'Age Calculator',
      accentColor: widget.categoryColor,
      exportData: _exportData,
      children: [
        Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildDatePicker(
                      'Date of Birth',
                      _birthDate,
                      (date) => setState(() => _birthDate = date),
                    ),
                    const SizedBox(height: 20),
                    _buildDatePicker(
                      'Current Date',
                      _currentDate,
                      (date) => setState(() => _currentDate = date),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              color: widget.categoryColor.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text('$_years', style: TextStyle(fontSize: 72, fontWeight: FontWeight.bold, color: widget.categoryColor)),
                    Text('Years Old', style: TextStyle(fontSize: 24, color: widget.categoryColor.withValues(alpha: 0.7))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text('Detailed Age', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: widget.categoryColor)),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildAgeDetail('$_years', 'Years'),
                        _buildAgeDetail('$_months', 'Months'),
                        _buildAgeDetail('$_days', 'Days'),
                      ],
                    ),
                    const Divider(height: 24),
                    _buildInfoRow('Total Months', '${(_ageDuration.inDays / 30).floor()}'),
                    const SizedBox(height: 8),
                    _buildInfoRow('Total Weeks', '${(_ageDuration.inDays / 7).floor()}'),
                    const SizedBox(height: 8),
                    _buildInfoRow('Total Days', '${_ageDuration.inDays}'),
                    const SizedBox(height: 8),
                    _buildInfoRow('Total Hours', '${_ageDuration.inHours}'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDatePicker(String label, DateTime date, Function(DateTime) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: widget.categoryColor)),
        const SizedBox(height: 12),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: date,
              firstDate: DateTime(1900),
              lastDate: DateTime.now(),
            );
            if (picked != null) onChanged(picked);
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${date.day}/${date.month}/${date.year}', style: const TextStyle(fontSize: 18)),
                Icon(Icons.calendar_today, color: widget.categoryColor),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAgeDetail(String value, String label) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: widget.categoryColor)),
        Text(label, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 15)),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
