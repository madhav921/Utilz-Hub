import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/logic/student_math.dart';
import '../../core/services/history_service.dart';
import '../../core/services/prefs.dart';
import 'student_widgets.dart';

class AttendanceSubject {
  final String id;
  String name;
  int attended;
  int held;

  AttendanceSubject({required this.id, required this.name, this.attended = 0, this.held = 0});

  Map<String, dynamic> toJson() => {'i': id, 'n': name, 'a': attended, 'h': held};

  factory AttendanceSubject.fromJson(Map<String, dynamic> j) => AttendanceSubject(
        id: j['i'] as String,
        name: j['n'] as String,
        attended: (j['a'] as num).toInt(),
        held: (j['h'] as num).toInt(),
      );
}

/// Local storage for the attendance tracker.
class AttendanceStore {
  static const _key = 'attendance_v1';
  static const _targetKey = 'attendance_target';

  static List<AttendanceSubject> load() {
    final raw = Prefs.instance.getString(_key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => AttendanceSubject.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<AttendanceSubject> list) =>
      Prefs.instance.setString(_key, jsonEncode(list.map((e) => e.toJson()).toList()));

  static double get target => Prefs.instance.getDouble(_targetKey) ?? 75;
  static Future<void> setTarget(double v) => Prefs.instance.setDouble(_targetKey, v);
}

class AttendanceScreen extends StatefulWidget {
  final Color categoryColor;
  const AttendanceScreen({super.key, required this.categoryColor});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late List<AttendanceSubject> _subjects;
  late double _target;

  /// Last action per subject for one-step undo.
  final Map<String, (int, int)> _undo = {};

  @override
  void initState() {
    super.initState();
    _subjects = AttendanceStore.load();
    _target = AttendanceStore.target;
  }

  Future<void> _persist() => AttendanceStore.save(_subjects);

  void _mark(AttendanceSubject s, {required bool present}) {
    HapticFeedback.selectionClick();
    setState(() {
      _undo[s.id] = (s.attended, s.held);
      s.held++;
      if (present) s.attended++;
    });
    _persist();
  }

  void _undoLast(AttendanceSubject s) {
    final prev = _undo.remove(s.id);
    if (prev == null) return;
    setState(() {
      s.attended = prev.$1;
      s.held = prev.$2;
    });
    _persist();
  }

  Future<void> _editSubject([AttendanceSubject? existing]) async {
    final r = await showDialog<({String name, int attended, int held})>(
      context: context,
      builder: (_) => _SubjectDialog(existing: existing),
    );
    if (r == null) return;
    setState(() {
      if (existing == null) {
        _subjects.add(AttendanceSubject(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: r.name,
          attended: r.attended,
          held: r.held,
        ));
      } else {
        existing
          ..name = r.name
          ..attended = r.attended
          ..held = r.held;
        _undo.remove(existing.id);
      }
    });
    _persist();
  }

  Future<void> _delete(AttendanceSubject s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${s.name}?'),
        content: const Text('Its attendance count will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _subjects.remove(s));
      _persist();
    }
  }

  Future<void> _pickTarget() async {
    var value = _target;
    final picked = await showDialog<double>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Minimum attendance'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${value.round()}%',
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
              Slider(
                value: value,
                min: 50,
                max: 95,
                divisions: 45,
                label: '${value.round()}%',
                onChanged: (v) => setLocal(() => value = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, value), child: const Text('Set')),
          ],
        ),
      ),
    );
    if (picked != null) {
      setState(() => _target = picked.roundToDouble());
      AttendanceStore.setTarget(_target);
    }
  }

  Color _statusColor(double pct) {
    if (pct >= _target) return const Color(0xFF16A34A);
    if (pct >= _target - 5) return const Color(0xFFD97706);
    return const Color(0xFFDC2626);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.categoryColor;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Attendance'),
          foregroundColor: c,
          actions: [
            TextButton.icon(
              onPressed: _pickTarget,
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: Text('Target ${_target.round()}%'),
            ),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'My subjects'), Tab(text: 'Quick check')]),
        ),
        floatingActionButton: Builder(
          builder: (ctx) {
            return FloatingActionButton.extended(
              key: const Key('add_subject'),
              onPressed: () => _editSubject(),
              icon: const Icon(Icons.add),
              label: const Text('Subject'),
            );
          },
        ),
        body: TabBarView(
          children: [
            _subjectsTab(context),
            _QuickCheck(color: c, target: _target),
          ],
        ),
      ),
    );
  }

  Widget _subjectsTab(BuildContext context) {
    final theme = Theme.of(context);
    if (_subjects.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 40),
          Icon(Icons.fact_check_outlined, size: 64, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text('Track every class',
              textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Add your subjects, then tap Present or Absent after each class. '
            'You’ll always know how many classes you can miss and still stay above '
            '${_target.round()}%.',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      );
    }

    final totalA = _subjects.fold<int>(0, (s, e) => s + e.attended);
    final totalH = _subjects.fold<int>(0, (s, e) => s + e.held);
    final overall = attendanceStatus(totalA, totalH, _target);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        Card(
          child: ListTile(
            title: const Text('Overall'),
            subtitle: Text('$totalA of $totalH classes'),
            trailing: Text('${overall.percent.toStringAsFixed(1)}%',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: totalH == 0 ? null : _statusColor(overall.percent))),
          ),
        ),
        const SizedBox(height: 8),
        for (final s in _subjects) ...[
          _subjectCard(s),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _subjectCard(AttendanceSubject s) {
    final theme = Theme.of(context);
    final st = attendanceStatus(s.attended, s.held, _target);
    final color = s.held == 0 ? theme.colorScheme.onSurfaceVariant : _statusColor(st.percent);
    final message = s.held == 0
        ? 'No classes marked yet'
        : st.mustAttend > 0
            ? 'Attend the next ${st.mustAttend} class${st.mustAttend == 1 ? '' : 'es'} to reach ${_target.round()}%'
            : st.canSkip > 0
                ? 'You can miss ${st.canSkip} class${st.canSkip == 1 ? '' : 'es'} and stay above ${_target.round()}%'
                : 'On the edge — don’t miss the next class';

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(s.name,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Text(s.held == 0 ? '—' : '${st.percent.toStringAsFixed(1)}%',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'edit') _editSubject(s);
                    if (v == 'undo') _undoLast(s);
                    if (v == 'delete') _delete(s);
                  },
                  itemBuilder: (_) => [
                    if (_undo.containsKey(s.id))
                      const PopupMenuItem(value: 'undo', child: Text('Undo last mark')),
                    const PopupMenuItem(value: 'edit', child: Text('Edit / rename')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            Text('${s.attended} / ${s.held} attended',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: s.held == 0 ? 0 : st.percent / 100,
                minHeight: 6,
                color: color,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 8),
            Text(message, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    key: Key('present_${s.id}'),
                    onPressed: () => _mark(s, present: true),
                    icon: const Icon(Icons.check),
                    label: const Text('Present'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    key: Key('absent_${s.id}'),
                    onPressed: () => _mark(s, present: false),
                    icon: const Icon(Icons.close),
                    label: const Text('Absent'),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickCheck extends StatefulWidget {
  final Color color;
  final double target;
  const _QuickCheck({required this.color, required this.target});

  @override
  State<_QuickCheck> createState() => _QuickCheckState();
}

class _QuickCheckState extends State<_QuickCheck> {
  final _attended = TextEditingController();
  final _held = TextEditingController();
  final _remaining = TextEditingController();

  @override
  void dispose() {
    _record();
    _attended.dispose();
    _held.dispose();
    _remaining.dispose();
    super.dispose();
  }

  void _record() {
    final a = int.tryParse(_attended.text), h = int.tryParse(_held.text);
    if (a == null || h == null || h == 0 || a > h) return;
    final st = attendanceStatus(a, h, widget.target);
    final data = {
      'Attended': '$a / $h',
      'Attendance': '${st.percent.toStringAsFixed(1)}%',
      'Target': '${widget.target.round()}%',
      if (st.mustAttend > 0) 'Must attend': '${st.mustAttend}' else 'Can miss': '${st.canSkip}',
    };
    // Deferred: this runs during dispose.
    scheduleMicrotask(
        () => HistoryService.record(toolId: 'attendance', toolName: 'Attendance', data: data));
  }

  @override
  Widget build(BuildContext context) {
    final a = int.tryParse(_attended.text);
    final h = int.tryParse(_held.text);
    final rem = int.tryParse(_remaining.text);
    Widget? result;
    if (a != null && h != null && h > 0) {
      if (a > h) {
        result = const InlineMessage('Attended can’t be more than held', error: true);
      } else {
        final st = attendanceStatus(a, h, widget.target);
        final rows = <(String, String)>[
          ('Target', '${widget.target.round()}%'),
          if (st.mustAttend > 0) ('Attend in a row to reach target', '${st.mustAttend}'),
          if (st.mustAttend == 0) ('Can miss in a row', '${st.canSkip}'),
        ];
        if (rem != null && rem > 0) {
          final totalAll = h + rem;
          final maxMiss = (a + rem) - (widget.target / 100 * totalAll - 1e-9).ceil();
          final best = (a + rem) / totalAll * 100;
          rows.add(('Remaining classes in term', '$rem'));
          rows.add(('Best possible by term end', '${best.toStringAsFixed(1)}%'));
          rows.add(maxMiss >= 0
              ? ('Max you can miss of the remaining', '$maxMiss')
              : ('Target reachable this term?', 'No'));
        }
        result = ResultPanel(
          headlineLabel: 'Current attendance',
          headline: '${st.percent.toStringAsFixed(2)}%',
          color: st.onTrack ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
          rows: rows,
        );
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: NumField(
                key: const Key('qa_attended'),
                controller: _attended,
                label: 'Classes attended',
                decimal: false,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: NumField(
                key: const Key('qa_held'),
                controller: _held,
                label: 'Classes held',
                decimal: false,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        NumField(
          controller: _remaining,
          label: 'Classes left this term (optional)',
          decimal: false,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        result ?? const InlineMessage('Enter classes attended and held to see where you stand.'),
      ],
    );
  }
}

/// Add / edit dialog. Owns its controllers so they outlive the close animation.
class _SubjectDialog extends StatefulWidget {
  final AttendanceSubject? existing;
  const _SubjectDialog({this.existing});

  @override
  State<_SubjectDialog> createState() => _SubjectDialogState();
}

class _SubjectDialogState extends State<_SubjectDialog> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _attended =
      TextEditingController(text: widget.existing != null ? '${widget.existing!.attended}' : '');
  late final _held =
      TextEditingController(text: widget.existing != null ? '${widget.existing!.held}' : '');
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _attended.dispose();
    _held.dispose();
    super.dispose();
  }

  void _save() {
    final a = int.tryParse(_attended.text) ?? 0;
    final h = int.tryParse(_held.text) ?? 0;
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter a subject name');
    } else if (a > h) {
      setState(() => _error = 'Attended can’t be more than held');
    } else {
      Navigator.pop(context, (name: _name.text.trim(), attended: a, held: h));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add subject' : 'Edit subject'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('subject_name'),
              controller: _name,
              autofocus: widget.existing == null,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Subject name'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: NumField(controller: _attended, label: 'Attended', decimal: false)),
                const SizedBox(width: 12),
                Expanded(child: NumField(controller: _held, label: 'Held', decimal: false)),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              InlineMessage(_error!, error: true),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          key: const Key('subject_save'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
