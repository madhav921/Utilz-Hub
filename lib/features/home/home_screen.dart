import 'package:flutter/material.dart';

import '../../core/models/tool_category.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/history_service.dart';
import '../professions/professions_screen.dart';
import '../settings/settings_screen.dart';
import 'category_screen.dart';
import 'tool_router.dart';

/// Order of categories on the home screen (student-first).
const homeCategoryOrder = [
  'student',
  'math',
  'converters',
  'geometry',
  'time_date',
  'finance',
  'business',
  'everyday',
  'health',
  'engineering',
  'digital',
  'real_estate',
];

/// Quick-access grid on the home screen.
const studentQuickToolIds = [
  'scientific_calculator',
  'attendance',
  'marks_grades',
  'gpa_cgpa',
  'equation_solver',
  'statistics',
  'length',
  'study_timer',
];

List<ToolCategory> get homeCategories {
  final byId = {for (final c in defaultCategories) c.id: c};
  return [
    for (final id in homeCategoryOrder)
      if (byId[id] != null && byId[id]!.showOnHome) byId[id]!,
  ];
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Utilz Hub'),
        actions: [
          IconButton(
            key: const Key('open_settings'),
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        key: const Key('home_list'),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // ── Search ─────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Material(
              color: theme.inputDecorationTheme.fillColor,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                key: const Key('home_search'),
                borderRadius: BorderRadius.circular(14),
                onTap: () => showSearch(context: context, delegate: ToolSearchDelegate()),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Row(
                    children: [
                      Icon(Icons.search, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 10),
                      Text('Search ${allToolsById.length} tools',
                          style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Student essentials ─────────────────────────
          _SectionHeader(
            title: 'Student essentials',
            action: 'All',
            onAction: () => _openCategory(context, 'student'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 0.86,
              children: [
                for (final id in studentQuickToolIds)
                  if (allToolsById[id] != null) _QuickTool(tool: allToolsById[id]!),
              ],
            ),
          ),

          // ── Favourites ─────────────────────────────────
          ValueListenableBuilder<int>(
            valueListenable: CacheService.favouritesRevision,
            builder: (context, _, __) => _ToolStrip(
              title: 'Favourites',
              ids: CacheService.favouritesNow,
            ),
          ),

          // ── Recent ─────────────────────────────────────
          ValueListenableBuilder<int>(
            valueListenable: RecentToolsService.revision,
            builder: (context, _, __) => _ToolStrip(
              title: 'Recently used',
              ids: RecentToolsService.ids,
            ),
          ),

          // ── Categories ─────────────────────────────────
          const _SectionHeader(title: 'All tools'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: Column(
                children: [
                  for (final cat in homeCategories) ...[
                    _CategoryTile(category: cat),
                    if (cat != homeCategories.last) const Divider(height: 1, indent: 72),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.badge_outlined)),
                title: const Text('Browse by role'),
                subtitle: const Text('Tools grouped for school, college & professions'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfessionsScreen()),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static void _openCategory(BuildContext context, String id) {
    final cat = defaultCategories.firstWhere((c) => c.id == id);
    Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryScreen(category: cat)));
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const _SectionHeader({required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.2)),
          ),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

class _QuickTool extends StatelessWidget {
  final Tool tool;
  const _QuickTool({required this.tool});

  @override
  Widget build(BuildContext context) {
    final color = categoryForTool(tool.id)?.color ?? Theme.of(context).colorScheme.primary;
    return InkWell(
      key: Key('quick_${tool.id}'),
      borderRadius: BorderRadius.circular(14),
      onTap: () => ToolRouter.open(context, tool),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(tool.icon, color: color, size: 26),
            ),
            const SizedBox(height: 6),
            Text(
              _shortName(tool.name),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.15),
            ),
          ],
        ),
      ),
    );
  }

  static String _shortName(String name) => switch (name) {
        'Scientific Calculator' => 'Calculator',
        'Attendance Tracker' => 'Attendance',
        'Equation Solver' => 'Equations',
        'Length' => 'Unit Converter',
        _ => name,
      };
}

/// Horizontal list of tool chips (favourites / recents). Hidden when empty.
class _ToolStrip extends StatelessWidget {
  final String title;
  final List<String> ids;
  const _ToolStrip({required this.title, required this.ids});

  @override
  Widget build(BuildContext context) {
    final tools = [for (final id in ids) if (allToolsById[id] != null) allToolsById[id]!];
    if (tools.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(title: title),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: tools.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final t = tools[i];
              final color = categoryForTool(t.id)?.color;
              return ActionChip(
                avatar: Icon(t.icon, size: 18, color: color),
                label: Text(t.name),
                onPressed: () => ToolRouter.open(context, t),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final ToolCategory category;
  const _CategoryTile({required this.category});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: Key('category_${category.id}'),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: category.color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(category.icon, color: category.color, size: 22),
      ),
      title: Text(category.name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('${category.tools.length} tools'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CategoryScreen(category: category)),
      ),
    );
  }
}

/// Global tool search (name, description or category).
class ToolSearchDelegate extends SearchDelegate<Tool?> {
  ToolSearchDelegate() : super(searchFieldLabel: 'Search tools');

  @override
  List<Widget> buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
      ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => close(context, null),
      );

  @override
  Widget buildResults(BuildContext context) => _results(context);

  @override
  Widget buildSuggestions(BuildContext context) => _results(context);

  static List<(Tool, ToolCategory)> search(String query) {
    final q = query.trim().toLowerCase();
    final out = <(Tool, ToolCategory)>[];
    for (final cat in defaultCategories) {
      for (final tool in cat.tools) {
        if (q.isEmpty ||
            tool.name.toLowerCase().contains(q) ||
            tool.description.toLowerCase().contains(q) ||
            cat.name.toLowerCase().contains(q)) {
          out.add((tool, cat));
        }
      }
    }
    // Name matches first.
    out.sort((a, b) {
      final an = a.$1.name.toLowerCase().contains(q) ? 0 : 1;
      final bn = b.$1.name.toLowerCase().contains(q) ? 0 : 1;
      return an.compareTo(bn);
    });
    return out;
  }

  Widget _results(BuildContext context) {
    final results = search(query);
    if (results.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('No tools found', style: TextStyle(fontSize: 16)),
        ),
      );
    }
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, i) {
        final (tool, cat) = results[i];
        return ListTile(
          leading: Icon(tool.icon, color: cat.color),
          title: Text(tool.name),
          subtitle: Text(tool.description, maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () {
            close(context, tool);
            ToolRouter.open(context, tool);
          },
        );
      },
    );
  }
}
