import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Compact numeric text field used across the student tools.
class NumField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? suffix;
  final bool decimal;
  final bool signed;
  final ValueChanged<String>? onChanged;
  final TextInputAction? action;

  const NumField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.suffix,
    this.decimal = true,
    this.signed = false,
    this.onChanged,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal, signed: signed),
      textInputAction: action ?? TextInputAction.next,
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(signed ? (decimal ? r'[-0-9.]' : r'[-0-9]') : (decimal ? r'[0-9.]' : r'[0-9]')),
        ),
      ],
      decoration: InputDecoration(labelText: label, hintText: hint, suffixText: suffix),
      onChanged: onChanged,
    );
  }
}

/// A titled card with result rows and an optional highlighted headline.
class ResultPanel extends StatelessWidget {
  final String? headline;
  final String? headlineLabel;
  final Color color;
  final List<(String, String)> rows;
  final Widget? footer;

  const ResultPanel({
    super.key,
    this.headline,
    this.headlineLabel,
    required this.color,
    this.rows = const [],
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (headline != null) ...[
              if (headlineLabel != null)
                Text(headlineLabel!,
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  headline!,
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: color),
                ),
              ),
              if (rows.isNotEmpty) const Divider(height: 24),
            ],
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(label,
                          style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: SelectableText(
                        value,
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            if (footer != null) ...[const SizedBox(height: 8), footer!],
          ],
        ),
      ),
    );
  }
}

/// Small helper message (error / hint) shown under inputs.
class InlineMessage extends StatelessWidget {
  final String text;
  final bool error;
  const InlineMessage(this.text, {super.key, this.error = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: error ? cs.errorContainer : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(error ? Icons.error_outline : Icons.lightbulb_outline,
              size: 18, color: error ? cs.onErrorContainer : cs.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: TextStyle(color: error ? cs.onErrorContainer : cs.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

/// Segmented mode picker that scrolls if labels don't fit.
class ModePicker<T> extends StatelessWidget {
  final List<(T, String)> modes;
  final T selected;
  final ValueChanged<T> onChanged;

  const ModePicker({
    super.key,
    required this.modes,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SegmentedButton<T>(
        showSelectedIcon: false,
        segments: [
          for (final (value, label) in modes) ButtonSegment(value: value, label: Text(label)),
        ],
        selected: {selected},
        onSelectionChanged: (s) => onChanged(s.first),
      ),
    );
  }
}

/// Formats a double compactly for tables (no trailing zeros, max [dp] places).
String fmt(double v, {int dp = 4}) {
  if (v.isNaN) return '—';
  if (v.isInfinite) return '∞';
  if (v == v.roundToDouble() && v.abs() < 1e15) return v.toStringAsFixed(0);
  var s = v.toStringAsFixed(dp);
  if (s.contains('.')) {
    s = s.replaceAll(RegExp(r'0+$'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  return s == '-0' ? '0' : s;
}
