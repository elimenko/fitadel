import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/picture_comparator.dart';

/// Runs before every test file
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final folder = (goldenFileComparator as LocalFileComparator).basedir;
  goldenFileComparator = PictureComparator(folder.resolve('any_test.dart'));
  await _loadFonts();
  await testMain();
}

/// Tests draw text as boxes unless its font is loaded
Future<void> _loadFonts() async {
  final manifest = await rootBundle.loadString('FontManifest.json');
  for (final font in jsonDecode(manifest) as List) {
    final {'family': String family, 'fonts': List<dynamic> files} =
        font as Map<String, dynamic>;
    final loader = FontLoader(family);
    for (final file in files.cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(file['asset'] as String));
    }
    await loader.load();
  }
}
