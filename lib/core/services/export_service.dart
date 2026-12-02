import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Formats results as plain text and opens the Android share sheet
/// (a tiny native call — no share plugin needed).
class ExportService {
  static const _channel = MethodChannel('com.utilzhub/shortcuts');

  static String buildText(String title, Map<String, String> data) {
    final buf = StringBuffer()
      ..writeln(title)
      ..writeln('─' * 28);
    for (final e in data.entries) {
      buf.writeln('${e.key}: ${e.value}');
    }
    buf
      ..writeln()
      ..writeln('${DateFormat('d MMM yyyy, h:mm a').format(DateTime.now())} · Utilz Hub');
    return buf.toString();
  }

  /// Returns false if sharing isn't available (falls back to clipboard).
  static Future<bool> share(String title, Map<String, String> data) async {
    final text = buildText(title, data);
    try {
      final ok = await _channel.invokeMethod<bool>('shareText', {
        'text': text,
        'subject': 'Utilz Hub — $title',
      });
      if (ok == true) return true;
    } catch (_) {}
    await Clipboard.setData(ClipboardData(text: text));
    return false;
  }
}
