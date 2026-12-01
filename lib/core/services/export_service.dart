import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

/// Formats results as plain text and hands them to the system share sheet.
class ExportService {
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

  static Future<void> share(String title, Map<String, String> data) async {
    await Share.share(buildText(title, data), subject: 'Utilz Hub — $title');
  }
}
