import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/export_service.dart';
import '../services/history_service.dart';
import 'history_sheet.dart';
import 'save_button.dart';
import 'tool_context.dart';

/// Reusable scaffold for all calculator/converter screens.
///
/// * Consistent app bar with History, Save and a menu (Copy / Share).
/// * Automatically records the result ([exportData]) to local history once
///   the user has changed something and paused for a moment.
class CalculatorScaffold extends StatefulWidget {
  final String title;
  final Color accentColor;
  final String? infoText;
  final IconData? infoIcon;
  final List<Widget> children;
  final Map<String, String>? exportData;

  /// Optional — normally supplied by [ToolContext].
  final String? toolId;
  final String? categoryName;

  /// Set false for screens where history makes no sense.
  final bool recordHistory;

  const CalculatorScaffold({
    super.key,
    required this.title,
    required this.accentColor,
    this.infoText,
    this.infoIcon,
    required this.children,
    this.exportData,
    this.toolId,
    this.categoryName,
    this.recordHistory = true,
  });

  @override
  State<CalculatorScaffold> createState() => _CalculatorScaffoldState();
}

class _CalculatorScaffoldState extends State<CalculatorScaffold> {
  static const _debounce = Duration(milliseconds: 1500);

  Map<String, String>? _initial;
  bool _initialCaptured = false;
  Map<String, String>? _pending;
  Timer? _timer;

  String get _toolId =>
      ToolContext.maybeOf(context)?.toolId ??
      widget.toolId ??
      widget.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  String get _toolName => ToolContext.maybeOf(context)?.toolName ?? widget.title;

  String get _categoryName =>
      ToolContext.maybeOf(context)?.categoryName ?? widget.categoryName ?? '';

  bool get _hasData => widget.exportData != null && widget.exportData!.isNotEmpty;

  void _track() {
    if (!widget.recordHistory) return;
    final data = widget.exportData;
    if (!_initialCaptured) {
      _initialCaptured = true;
      _initial = data == null ? null : Map.of(data);
      return;
    }
    if (data == null || data.isEmpty) return;
    if (_initial != null && mapEquals(_initial, data)) return; // untouched defaults
    if (_pending != null && mapEquals(_pending, data)) return;
    _pending = Map.of(data);
    _timer?.cancel();
    _timer = Timer(_debounce, _flush);
  }

  void _flush() {
    _timer?.cancel();
    _timer = null;
    final data = _pending;
    _pending = null;
    if (data == null || data.isEmpty) return;
    if (data.values.any((v) => v.contains('NaN') || v.contains('Infinity'))) return;
    final id = _cachedToolId, name = _cachedToolName;
    // Deferred: may run from dispose(), when listeners must not rebuild.
    scheduleMicrotask(() => HistoryService.record(toolId: id, toolName: name, data: data));
  }

  late String _cachedToolId;
  late String _cachedToolName;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cachedToolId = _toolId;
    _cachedToolName = _toolName;
  }

  @override
  void dispose() {
    if (_pending != null) _flush(); // leaving the screen: keep the last result
    _timer?.cancel();
    super.dispose();
  }

  void _copy() {
    final buf = StringBuffer('${widget.title}\n');
    for (final e in widget.exportData!.entries) {
      buf.writeln('${e.key}: ${e.value}');
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied to clipboard'), duration: Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    _track();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, overflow: TextOverflow.ellipsis),
        foregroundColor: widget.accentColor,
        actions: [
          if (widget.recordHistory)
            IconButton(
              icon: const Icon(Icons.history),
              tooltip: 'History',
              onPressed: () {
                if (_pending != null) _flush();
                showToolHistory(context, toolId: _cachedToolId, toolName: _cachedToolName);
              },
            ),
          if (_hasData) ...[
            SaveButton(
              toolId: _cachedToolId,
              toolName: _cachedToolName,
              categoryName: _categoryName,
              data: widget.exportData!,
              accentColor: widget.accentColor,
            ),
            PopupMenuButton<String>(
              tooltip: 'More',
              onSelected: (v) {
                if (v == 'copy') _copy();
                if (v == 'share') {
                  final messenger = ScaffoldMessenger.of(context);
                  ExportService.share(widget.title, widget.exportData!).then((ok) {
                    if (!ok) {
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Sharing unavailable — copied instead')),
                      );
                    }
                  });
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'copy',
                  child: ListTile(
                    leading: Icon(Icons.copy),
                    title: Text('Copy result'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'share',
                  child: ListTile(
                    leading: Icon(Icons.share_outlined),
                    title: Text('Share'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      body: SafeArea(
        top: false,
        child: GestureDetector(
          // Tap outside a field to dismiss the keyboard.
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.translucent,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.infoText != null) ...[
                  _InfoCard(
                    text: widget.infoText!,
                    icon: widget.infoIcon ?? Icons.info_outline,
                    color: widget.accentColor,
                  ),
                  const SizedBox(height: 16),
                ],
                ...widget.children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;

  const _InfoCard({required this.text, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
