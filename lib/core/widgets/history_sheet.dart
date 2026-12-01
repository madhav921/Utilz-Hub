import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../services/history_service.dart';

/// Bottom sheet listing the history of a single tool.
///
/// [onPick] (optional) lets a tool restore an entry, e.g. the calculator
/// re-using an earlier expression.
Future<void> showToolHistory(
  BuildContext context, {
  required String toolId,
  required String toolName,
  void Function(HistoryEntry entry)? onPick,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => _ToolHistoryList(
        toolId: toolId,
        toolName: toolName,
        onPick: onPick,
        scroll: scroll,
      ),
    ),
  );
}

class _ToolHistoryList extends StatelessWidget {
  final String toolId;
  final String toolName;
  final void Function(HistoryEntry entry)? onPick;
  final ScrollController scroll;

  const _ToolHistoryList({
    required this.toolId,
    required this.toolName,
    required this.onPick,
    required this.scroll,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: HistoryService.revision,
      builder: (context, _, __) {
        final items = HistoryService.forTool(toolId);
        final theme = Theme.of(context);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text('$toolName history', style: theme.textTheme.titleMedium),
                  ),
                  if (items.isNotEmpty)
                    TextButton(
                      onPressed: () => HistoryService.clearTool(toolId),
                      child: const Text('Clear'),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: items.isEmpty
                  ? const _EmptyHistory()
                  : ListView.separated(
                      controller: scroll,
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, indent: 16),
                      itemBuilder: (context, i) => HistoryTile(
                        entry: items[i],
                        showToolName: false,
                        onTap: onPick == null
                            ? null
                            : () {
                                Navigator.pop(context);
                                onPick!(items[i]);
                              },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history, size: 48, color: c),
            const SizedBox(height: 12),
            Text('Nothing here yet.\nResults are saved here automatically.',
                textAlign: TextAlign.center, style: TextStyle(color: c)),
          ],
        ),
      ),
    );
  }
}

/// One history row: values, time, swipe to delete, long-press to copy.
class HistoryTile extends StatelessWidget {
  final HistoryEntry entry;
  final bool showToolName;
  final VoidCallback? onTap;

  const HistoryTile({
    super.key,
    required this.entry,
    this.showToolName = true,
    this.onTap,
  });

  static String timeLabel(DateTime at) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final t = DateFormat('h:mm a').format(at);
    if (day == today) return 'Today, $t';
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday, $t';
    return DateFormat('d MMM, h:mm a').format(at);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final values = entry.data.entries.toList();
    final shown = values.length > 4 ? values.sublist(values.length - 4) : values;
    return Dismissible(
      key: ValueKey(entry.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: theme.colorScheme.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete_outline, color: theme.colorScheme.onErrorContainer),
      ),
      onDismissed: (_) => HistoryService.delete(entry.id),
      child: InkWell(
        onTap: onTap,
        onLongPress: () {
          final text = values.map((e) => '${e.key}: ${e.value}').join('\n');
          Clipboard.setData(ClipboardData(text: '${entry.toolName}\n$text'));
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Copied'), duration: Duration(seconds: 1)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (showToolName)
                    Expanded(
                      child: Text(entry.toolName,
                          style: theme.textTheme.titleSmall,
                          overflow: TextOverflow.ellipsis),
                    )
                  else
                    const Spacer(),
                  Text(timeLabel(entry.at),
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: 4),
              for (final e in shown)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(
                          text: '${e.key}: ',
                          style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                      TextSpan(
                          text: e.value,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
