import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/data/constants.dart';
import '../../core/logic/expression.dart';

/// Physical (CODATA 2022) and mathematical constants. Tap to copy.
class ConstantsScreen extends StatefulWidget {
  final Color categoryColor;
  const ConstantsScreen({super.key, required this.categoryColor});

  @override
  State<ConstantsScreen> createState() => _ConstantsScreenState();
}

class _ConstantsScreenState extends State<ConstantsScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.toLowerCase();
    bool match(PhysicalConstant c) =>
        q.isEmpty || c.name.toLowerCase().contains(q) || c.symbol.toLowerCase().contains(q);
    final phys = physicalConstants.where(match).toList();
    final maths = mathConstants.where(match).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Science Constants'), foregroundColor: widget.categoryColor),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search constants',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          if (phys.isNotEmpty) const _Header('Physics & chemistry (CODATA 2022)'),
          for (final c in phys) _ConstantTile(c),
          if (maths.isNotEmpty) const _Header('Mathematics'),
          for (final c in maths) _ConstantTile(c),
          if (phys.isEmpty && maths.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('No constant matches')),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String text;
  const _Header(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}

class _ConstantTile extends StatelessWidget {
  final PhysicalConstant c;
  const _ConstantTile(this.c);

  @override
  Widget build(BuildContext context) {
    final value = formatNumber(c.value, significant: 12);
    return ListTile(
      leading: CircleAvatar(
        child: FittedBox(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Text(c.symbol, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ),
      title: Text(c.name),
      subtitle: Text('$value ${c.unit == '—' ? '' : c.unit}',
          style: const TextStyle(fontWeight: FontWeight.w600)),
      onTap: () {
        Clipboard.setData(ClipboardData(text: value));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Copied ${c.symbol} = $value'), duration: const Duration(seconds: 1)),
        );
      },
    );
  }
}
