import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs before every test file: loads the real Roboto + Material Icons fonts
/// so text is measured like on a phone (the default test font is much wider)
/// and layout-overflow checks are meaningful.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadMaterialFonts();
  await testMain();
}

Future<void> _loadMaterialFonts() async {
  final root = _flutterRoot();
  if (root == null) return;
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;
  final roboto = FontLoader('Roboto');
  final icons = FontLoader('MaterialIcons');
  var any = false;
  for (final f in dir.listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    final bytes = f.readAsBytes().then((b) => ByteData.view(b.buffer));
    if (name.startsWith('Roboto-') && !name.contains('Condensed') && name.endsWith('.ttf')) {
      roboto.addFont(bytes);
      any = true;
    } else if (name.startsWith('MaterialIcons-Regular')) {
      icons.addFont(bytes);
    }
  }
  if (any) await roboto.load();
  await icons.load();
}

String? _flutterRoot() {
  final env = Platform.environment['FLUTTER_ROOT'];
  if (env != null && env.isNotEmpty) return env;
  // …/flutter/bin/cache/artifacts/engine/<platform>/flutter_tester
  final exe = File(Platform.resolvedExecutable).absolute.path;
  final i = exe.indexOf('${Platform.pathSeparator}bin${Platform.pathSeparator}cache');
  return i > 0 ? exe.substring(0, i) : null;
}
