import 'package:flutter/material.dart';

import '../../core/services/home_shortcut_service.dart';
import '../history/history_screen.dart';
import '../my_space/my_space_screen.dart';
import '../student/scientific_calculator_screen.dart';
import 'home_screen.dart';
import 'tool_router.dart';

/// Root with bottom navigation: Home · Calculator · History · My Space.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  // Built lazily the first time each tab is opened (keeps start-up light).
  final List<Widget?> _pages = List.filled(4, null);

  Widget _page(int i) => _pages[i] ??= switch (i) {
        0 => const HomeScreen(),
        1 => const ScientificCalculatorScreen(embedded: true),
        2 => const HistoryScreen(),
        _ => const MySpaceScreen(),
      };

  @override
  void initState() {
    super.initState();
    _handleShortcutLaunch();
    HomeShortcutService.listen((toolId) {
      if (mounted) ToolRouter.openById(context, toolId);
    });
  }

  /// If the app was opened from a pinned home-screen shortcut, open the tool.
  Future<void> _handleShortcutLaunch() async {
    final toolId = await HomeShortcutService.getInitialToolId();
    if (toolId == null || !mounted) return;
    ToolRouter.openById(context, toolId);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Back on a secondary tab returns to Home instead of closing the app.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index != 0) setState(() => _index = 0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < 4; i++)
              _pages[i] != null || i == _index ? _page(i) : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              key: Key('nav_home'),
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              key: Key('nav_calculator'),
              icon: Icon(Icons.calculate_outlined),
              selectedIcon: Icon(Icons.calculate),
              label: 'Calculator',
            ),
            NavigationDestination(
              key: Key('nav_history'),
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'History',
            ),
            NavigationDestination(
              key: Key('nav_myspace'),
              icon: Icon(Icons.star_outline),
              selectedIcon: Icon(Icons.star),
              label: 'My Space',
            ),
          ],
        ),
      ),
    );
  }
}
