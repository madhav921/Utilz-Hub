import 'package:flutter/material.dart';

import '../../core/models/tool_category.dart';
import '../../core/services/history_service.dart';
import '../../core/services/saved_results_service.dart';
import '../../core/widgets/history_sheet.dart';
import '../home/tool_router.dart';
import '../saved/saved_results_screen.dart';

/// Automatic history of results plus bookmarked (saved) results.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _query = '';

  Future<void> _confirmClear({required bool saved}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(saved ? 'Delete all saved results?' : 'Clear all history?'),
        content: const Text('This can’t be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Clear')),
        ],
      ),
    );
    if (ok != true) return;
    if (saved) {
      await SavedResultsService.clearAll();
    } else {
      await HistoryService.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('History'),
          actions: [
            PopupMenuButton<String>(
              onSelected: (v) => _confirmClear(saved: v == 'saved'),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'history', child: Text('Clear history')),
                PopupMenuItem(value: 'saved', child: Text('Delete all saved')),
              ],
            ),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Recent'), Tab(text: 'Saved')]),
        ),
        body: TabBarView(
          children: [
            _recentTab(context),
            const SavedResultsScreen(embedded: true),
          ],
        ),
      ),
    );
  }

  Widget _recentTab(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: HistoryService.revision,
      builder: (context, _, __) {
        final q = _query.toLowerCase();
        final items = HistoryService.all
            .where((e) =>
                q.isEmpty ||
                e.toolName.toLowerCase().contains(q) ||
                e.data.values.any((v) => v.toLowerCase().contains(q)))
            .toList();

        if (HistoryService.all.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history, size: 64, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(height: 12),
                  Text('No history yet', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Every result you calculate is kept here automatically — on your phone only.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        }

        // Group by day label.
        final groups = <String, List<HistoryEntry>>{};
        for (final e in items) {
          final label = HistoryTile.timeLabel(e.at).split(',').first;
          (groups[label] ??= []).add(e);
        }

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search history',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('Nothing matches')),
              ),
            for (final entry in groups.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: Text(entry.key,
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: theme.colorScheme.primary)),
              ),
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final e in entry.value) ...[
                      HistoryTile(
                        entry: e,
                        onTap: allToolsById.containsKey(e.toolId)
                            ? () => ToolRouter.openById(context, e.toolId)
                            : null,
                      ),
                      if (e != entry.value.last) const Divider(height: 1, indent: 16),
                    ],
                  ],
                ),
              ),
            ],
            if (items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Swipe left to delete · long-press to copy · keeps the last ${HistoryService.maxEntries} results',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ),
          ],
        );
      },
    );
  }
}
