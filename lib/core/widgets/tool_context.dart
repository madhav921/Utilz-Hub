import 'package:flutter/widgets.dart';

/// Identifies the tool a screen belongs to. Inserted by the tool router so
/// every screen (and its history / save actions) knows its id and name.
class ToolContext extends InheritedWidget {
  final String toolId;
  final String toolName;
  final String categoryName;

  const ToolContext({
    super.key,
    required this.toolId,
    required this.toolName,
    required this.categoryName,
    required super.child,
  });

  static ToolContext? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ToolContext>();

  @override
  bool updateShouldNotify(ToolContext oldWidget) =>
      toolId != oldWidget.toolId || toolName != oldWidget.toolName;
}
