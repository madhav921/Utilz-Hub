import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/history_service.dart';
import '../../core/services/prefs.dart';

enum _Phase { focus, shortBreak, longBreak }

/// Pomodoro-style study timer. Runs while the app is open; time is computed
/// from wall-clock so it stays correct if the screen was briefly left.
class StudyTimerScreen extends StatefulWidget {
  final Color categoryColor;
  const StudyTimerScreen({super.key, required this.categoryColor});

  @override
  State<StudyTimerScreen> createState() => _StudyTimerScreenState();
}

class _StudyTimerScreenState extends State<StudyTimerScreen> with WidgetsBindingObserver {
  static const _focusKey = 'timer_focus_min';
  static const _shortKey = 'timer_short_min';
  static const _longKey = 'timer_long_min';
  static const _logKey = 'timer_log_v1'; // "yyyy-mm-dd|minutes" entries

  int _focusMin = 25, _shortMin = 5, _longMin = 15;
  _Phase _phase = _Phase.focus;
  int _completedFocus = 0;
  DateTime? _endsAt; // running when non-null
  Duration _remaining = const Duration(minutes: 25);
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final p = Prefs.instance;
    _focusMin = p.getInt(_focusKey) ?? 25;
    _shortMin = p.getInt(_shortKey) ?? 5;
    _longMin = p.getInt(_longKey) ?? 15;
    _remaining = Duration(minutes: _focusMin);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  int get _phaseMinutes => switch (_phase) {
        _Phase.focus => _focusMin,
        _Phase.shortBreak => _shortMin,
        _Phase.longBreak => _longMin,
      };

  bool get _running => _endsAt != null;

  void _start() {
    setState(() => _endsAt = DateTime.now().add(_remaining));
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  void _pause() {
    _ticker?.cancel();
    setState(() {
      if (_endsAt != null) _remaining = _endsAt!.difference(DateTime.now());
      _endsAt = null;
    });
  }

  void _reset() {
    _ticker?.cancel();
    setState(() {
      _endsAt = null;
      _remaining = Duration(minutes: _phaseMinutes);
    });
  }

  void _tick() {
    if (_endsAt == null || !mounted) return;
    final left = _endsAt!.difference(DateTime.now());
    if (left <= Duration.zero) {
      _finishPhase();
    } else {
      setState(() => _remaining = left);
    }
  }

  void _finishPhase() {
    _ticker?.cancel();
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
    final finished = _phase;
    if (finished == _Phase.focus) {
      _completedFocus++;
      _logFocus(_focusMin);
    }
    setState(() {
      _endsAt = null;
      if (finished == _Phase.focus) {
        _phase = _completedFocus % 4 == 0 ? _Phase.longBreak : _Phase.shortBreak;
      } else {
        _phase = _Phase.focus;
      }
      _remaining = Duration(minutes: _phaseMinutes);
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(finished == _Phase.focus
            ? 'Focus session done! Time for a break.'
            : 'Break over — ready to focus?'),
      ));
    }
  }

  void _skip() {
    _ticker?.cancel();
    setState(() {
      _endsAt = null;
      _phase = _phase == _Phase.focus ? _Phase.shortBreak : _Phase.focus;
      _remaining = Duration(minutes: _phaseMinutes);
    });
  }

  String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  List<String> get _log => Prefs.instance.getStringList(_logKey) ?? const [];

  void _logFocus(int minutes) {
    final log = [..._log, '${_today()}|$minutes'];
    // keep ~60 days of sessions
    if (log.length > 500) log.removeRange(0, log.length - 500);
    Prefs.instance.setStringList(_logKey, log);
    final today = _todayMinutes + 0;
    HistoryService.record(toolId: 'study_timer', toolName: 'Study Timer', data: {
      'Session': '$minutes min focus',
      'Focus today': '$today min',
    });
  }

  int get _todayMinutes => _log
      .where((e) => e.startsWith(_today()))
      .map((e) => int.tryParse(e.split('|').last) ?? 0)
      .fold(0, (a, b) => a + b);

  int get _weekMinutes {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return _log.map((e) {
      final parts = e.split('|');
      final d = DateTime.tryParse(parts.first);
      if (d == null || d.isBefore(cutoff)) return 0;
      return int.tryParse(parts.last) ?? 0;
    }).fold(0, (a, b) => a + b);
  }

  Future<void> _editDurations() async {
    var f = _focusMin.toDouble(), s = _shortMin.toDouble(), l = _longMin.toDouble();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          Widget slider(String label, double v, double min, double max, ValueChanged<double> on) =>
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$label: ${v.round()} min'),
                  Slider(value: v, min: min, max: max, divisions: (max - min).round(), onChanged: on),
                ],
              );
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                slider('Focus', f, 5, 90, (v) => setLocal(() => f = v)),
                slider('Short break', s, 1, 30, (v) => setLocal(() => s = v)),
                slider('Long break', l, 5, 45, (v) => setLocal(() => l = v)),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (ok == true) {
      _ticker?.cancel();
      setState(() {
        _focusMin = f.round();
        _shortMin = s.round();
        _longMin = l.round();
        _endsAt = null;
        _remaining = Duration(minutes: _phaseMinutes);
      });
      final p = Prefs.instance;
      p.setInt(_focusKey, _focusMin);
      p.setInt(_shortKey, _shortMin);
      p.setInt(_longKey, _longMin);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = widget.categoryColor;
    final total = Duration(minutes: _phaseMinutes).inMilliseconds;
    final progress = total == 0 ? 0.0 : 1 - _remaining.inMilliseconds / total;
    final secs = (_remaining.inMilliseconds / 1000).ceil().clamp(0, 99999);
    final mm = (secs ~/ 60).toString().padLeft(2, '0');
    final ss = (secs % 60).toString().padLeft(2, '0');
    final phaseLabel = switch (_phase) {
      _Phase.focus => 'Focus',
      _Phase.shortBreak => 'Short break',
      _Phase.longBreak => 'Long break',
    };
    final phaseColor = _phase == _Phase.focus ? c : const Color(0xFF16A34A);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Timer'),
        foregroundColor: c,
        actions: [
          IconButton(
            tooltip: 'Durations',
            icon: const Icon(Icons.tune),
            onPressed: _editDurations,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: Text(phaseLabel.toUpperCase(),
                  style: TextStyle(
                      letterSpacing: 2, fontWeight: FontWeight.w800, color: phaseColor)),
            ),
            const SizedBox(height: 24),
            Center(
              child: SizedBox(
                width: 240,
                height: 240,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress.clamp(0, 1),
                      strokeWidth: 10,
                      color: phaseColor,
                      backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      strokeCap: StrokeCap.round,
                    ),
                    Center(
                      child: Text('$mm:$ss',
                          key: const Key('timer_text'),
                          style: const TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.w300,
                              fontFeatures: [FontFeature.tabularFigures()])),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.outlined(
                  tooltip: 'Reset',
                  onPressed: _reset,
                  icon: const Icon(Icons.replay),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 150,
                  height: 56,
                  child: FilledButton.icon(
                    key: const Key('timer_start'),
                    style: FilledButton.styleFrom(backgroundColor: phaseColor),
                    onPressed: _running ? _pause : _start,
                    icon: Icon(_running ? Icons.pause : Icons.play_arrow),
                    label: Text(_running ? 'Pause' : 'Start'),
                  ),
                ),
                const SizedBox(width: 16),
                IconButton.outlined(
                  tooltip: 'Skip',
                  onPressed: _skip,
                  icon: const Icon(Icons.skip_next),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _Stat(label: 'Sessions now', value: '$_completedFocus'),
                    _Stat(label: 'Focus today', value: '$_todayMinutes min'),
                    _Stat(label: 'Last 7 days', value: '${(_weekMinutes / 60).toStringAsFixed(1)} h'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Focus $_focusMin · short break $_shortMin · long break $_longMin (after 4 sessions). '
              'Keep the app open while the timer runs.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(value, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label, style: theme.textTheme.labelSmall),
      ],
    );
  }
}
