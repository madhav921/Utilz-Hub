import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'prefs.dart';

/// One automatically recorded result.
class HistoryEntry {
  final String id;
  final String toolId;
  final String toolName;
  final Map<String, String> data;
  final DateTime at;

  const HistoryEntry({
    required this.id,
    required this.toolId,
    required this.toolName,
    required this.data,
    required this.at,
  });

  Map<String, dynamic> toJson() => {
        'i': id,
        't': toolId,
        'n': toolName,
        'd': data,
        'a': at.millisecondsSinceEpoch,
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> j) => HistoryEntry(
        id: j['i'] as String,
        toolId: j['t'] as String,
        toolName: j['n'] as String,
        data: (j['d'] as Map).map((k, v) => MapEntry(k.toString(), v.toString())),
        at: DateTime.fromMillisecondsSinceEpoch(j['a'] as int),
      );

  /// Short one-line summary (last 2 values) for list tiles.
  String get summary {
    final entries = data.entries.toList();
    final tail = entries.length <= 2 ? entries : entries.sublist(entries.length - 2);
    return tail.map((e) => '${e.key}: ${e.value}').join('  ·  ');
  }
}

/// Local, automatic history of results across every tool.
///
/// Everything stays on the device (SharedPreferences). Capped at
/// [maxEntries]; oldest entries are dropped first.
class HistoryService {
  static const _key = 'history_v1';
  static const int maxEntries = 300;

  /// Bumped whenever history changes so screens can rebuild.
  static final ValueNotifier<int> revision = ValueNotifier(0);

  static List<HistoryEntry>? _cache;

  static List<HistoryEntry> get all {
    if (_cache != null) return _cache!;
    final raw = Prefs.instance.getString(_key);
    if (raw == null || raw.isEmpty) return _cache = [];
    try {
      final list = jsonDecode(raw) as List;
      _cache = list.map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      _cache = [];
    }
    return _cache!;
  }

  static List<HistoryEntry> forTool(String toolId) =>
      all.where((e) => e.toolId == toolId).toList();

  /// Records a result unless it is identical to the latest entry of that tool.
  static Future<void> record({
    required String toolId,
    required String toolName,
    required Map<String, String> data,
  }) async {
    if (data.isEmpty) return;
    final list = all;
    final latest = list.where((e) => e.toolId == toolId).firstOrNull;
    if (latest != null && mapEquals(latest.data, data)) return;
    final now = DateTime.now();
    list.insert(
      0,
      HistoryEntry(
        id: '${toolId}_${now.microsecondsSinceEpoch}',
        toolId: toolId,
        toolName: toolName,
        data: Map.unmodifiable(data),
        at: now,
      ),
    );
    if (list.length > maxEntries) list.removeRange(maxEntries, list.length);
    await _persist();
  }

  static Future<void> delete(String id) async {
    all.removeWhere((e) => e.id == id);
    await _persist();
  }

  static Future<void> clearTool(String toolId) async {
    all.removeWhere((e) => e.toolId == toolId);
    await _persist();
  }

  static Future<void> clear() async {
    _cache = [];
    await _persist();
  }

  static Future<void> _persist() async {
    revision.value++;
    await Prefs.instance.setString(_key, jsonEncode(all.map((e) => e.toJson()).toList()));
  }

  /// For tests.
  static void resetCache() => _cache = null;
}

/// Recently opened tools (most recent first).
class RecentToolsService {
  static const _key = 'recent_tools_v1';
  static const int maxItems = 12;
  static final ValueNotifier<int> revision = ValueNotifier(0);

  static List<String> get ids => Prefs.instance.getStringList(_key) ?? const [];

  static Future<void> add(String toolId) async {
    final list = [toolId, ...ids.where((id) => id != toolId)];
    if (list.length > maxItems) list.removeRange(maxItems, list.length);
    revision.value++;
    await Prefs.instance.setStringList(_key, list);
  }

  static Future<void> clear() async {
    revision.value++;
    await Prefs.instance.remove(_key);
  }
}
