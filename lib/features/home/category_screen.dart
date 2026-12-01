import 'package:flutter/material.dart';

import '../../core/models/tool_category.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/home_shortcut_service.dart';
import 'tool_router.dart';

/// Simple list of the tools in one category, with a favourite toggle and a
/// long-press menu (favourite / add to home screen).
class CategoryScreen extends StatelessWidget {
  final ToolCategory category;
  const CategoryScreen({super.key, required this.category});

  static Future<void> toggleFavourite(BuildContext context, Tool tool) async {
    final favs = CacheService.favouritesNow;
    if (!favs.contains(tool.id) && favs.length >= CacheService.maxFavourites) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You can have up to ${CacheService.maxFavourites} favourites')),
      );
      return;
    }
    await CacheService.toggleFavourite(tool.id);
  }

  static void showToolMenu(BuildContext context, Tool tool, Color color) {
    final isFav = CacheService.favouritesNow.contains(tool.id);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(tool.icon, color: color),
              title: Text(tool.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(tool.description),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(isFav ? Icons.star : Icons.star_border),
              title: Text(isFav ? 'Remove from favourites' : 'Add to favourites'),
              onTap: () {
                Navigator.pop(ctx);
                toggleFavourite(context, tool);
              },
            ),
            ListTile(
              leading: const Icon(Icons.add_to_home_screen),
              title: const Text('Add to phone home screen'),
              onTap: () {
                Navigator.pop(ctx);
                HomeShortcutService.confirmAndPin(
                  context,
                  toolId: tool.id,
                  toolName: tool.name,
                  icon: tool.icon,
                  accentColor: color,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = category.color;
    return Scaffold(
      appBar: AppBar(title: Text(category.name)),
      body: ValueListenableBuilder<int>(
        valueListenable: CacheService.favouritesRevision,
        builder: (context, _, __) {
          final favs = CacheService.favouritesNow;
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: category.tools.length,
            separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
            itemBuilder: (context, i) {
              final tool = category.tools[i];
              final isFav = favs.contains(tool.id);
              return ListTile(
                key: Key('tool_${tool.id}'),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: c.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(tool.icon, color: c, size: 22),
                ),
                title: Text(tool.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(tool.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  tooltip: isFav ? 'Remove favourite' : 'Add favourite',
                  icon: Icon(isFav ? Icons.star : Icons.star_border,
                      color: isFav ? const Color(0xFFF59E0B) : null),
                  onPressed: () => toggleFavourite(context, tool),
                ),
                onTap: () => ToolRouter.open(context, tool),
                onLongPress: () => showToolMenu(context, tool, c),
              );
            },
          );
        },
      ),
    );
  }
}
