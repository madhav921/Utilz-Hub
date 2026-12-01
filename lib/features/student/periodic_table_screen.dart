import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/data/periodic_table.dart';

/// Searchable periodic table (list view, works offline).
class PeriodicTableScreen extends StatefulWidget {
  final Color categoryColor;
  const PeriodicTableScreen({super.key, required this.categoryColor});

  @override
  State<PeriodicTableScreen> createState() => _PeriodicTableScreenState();
}

class _PeriodicTableScreenState extends State<PeriodicTableScreen> {
  String _q = '';
  String? _category;

  static const categoryColors = <String, Color>{
    'Alkali metal': Color(0xFFEF4444),
    'Alkaline earth metal': Color(0xFFF97316),
    'Transition metal': Color(0xFFEAB308),
    'Post-transition metal': Color(0xFF14B8A6),
    'Metalloid': Color(0xFF22C55E),
    'Nonmetal': Color(0xFF3B82F6),
    'Halogen': Color(0xFF06B6D4),
    'Noble gas': Color(0xFF8B5CF6),
    'Lanthanide': Color(0xFFEC4899),
    'Actinide': Color(0xFFD946EF),
    'Unknown': Color(0xFF9CA3AF),
  };

  List<ChemElement> get _filtered {
    final q = _q.trim().toLowerCase();
    return elements.where((e) {
      if (_category != null && e.category != _category) return false;
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) ||
          e.symbol.toLowerCase() == q ||
          e.symbol.toLowerCase().startsWith(q) ||
          '${e.number}' == q;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    return Scaffold(
      appBar: AppBar(title: const Text('Periodic Table'), foregroundColor: widget.categoryColor),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              key: const Key('element_search'),
              decoration: const InputDecoration(
                hintText: 'Search name, symbol or number',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _category == null,
                    onSelected: (_) => setState(() => _category = null),
                  ),
                ),
                for (final cat in categoryColors.keys.where((k) => k != 'Unknown'))
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: categoryColors[cat], radius: 6),
                      label: Text(cat),
                      selected: _category == cat,
                      onSelected: (_) => setState(() => _category = _category == cat ? null : cat),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('No element matches'))
                : ListView.builder(
                    itemCount: list.length,
                    itemExtent: 64,
                    itemBuilder: (context, i) => _ElementTile(element: list[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ElementTile extends StatelessWidget {
  final ChemElement element;
  const _ElementTile({required this.element});

  @override
  Widget build(BuildContext context) {
    final e = element;
    final color = _PeriodicTableScreenState.categoryColors[e.category] ?? Colors.grey;
    return ListTile(
      onTap: () => _showDetails(context, e, color),
      leading: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.6)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${e.number}', style: const TextStyle(fontSize: 9)),
            Text(e.symbol, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
      title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('${e.category} · ${e.mass} u', maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text('P${e.period}${e.group != null ? ' · G${e.group}' : ''}',
          style: Theme.of(context).textTheme.labelSmall),
    );
  }

  static void _showDetails(BuildContext context, ChemElement e, Color color) {
    final rows = <(String, String)>[
      ('Atomic number', '${e.number}'),
      ('Atomic mass', '${e.mass} u'),
      ('Category', e.category),
      ('Group', e.group?.toString() ?? '— (f-block)'),
      ('Period', '${e.period}'),
      ('Block', e.block),
      ('Electron configuration', e.configuration),
      ('Electronegativity (Pauling)', e.electronegativity?.toStringAsFixed(2) ?? '—'),
    ];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(e.symbol,
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(e.name, style: Theme.of(ctx).textTheme.headlineSmall),
                  ),
                  IconButton(
                    tooltip: 'Copy',
                    icon: const Icon(Icons.copy),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(
                          text: '${e.name} (${e.symbol})\n${rows.map((r) => '${r.$1}: ${r.$2}').join('\n')}'));
                      Navigator.pop(ctx);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final (k, v) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text(k)),
                      Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
