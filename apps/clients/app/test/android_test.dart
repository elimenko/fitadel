/// What only Android reads. Nothing in the app would notice a mistake there.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final comment = RegExp('<!--.*?-->', dotAll: true);
  String read(String file) =>
      File('android/app/src/main/$file')
          .readAsStringSync()
          .replaceAll(comment, '');

  test('the sign-in is neither backed up nor copied to a new phone', () {
    final manifest = read('AndroidManifest.xml');
    final rules = read('res/xml/data_extraction_rules.xml');

    expect(manifest, contains('android:allowBackup="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    final copying = RegExp(
      '<device-transfer>(.*)</device-transfer>',
      dotAll: true,
    ).firstMatch(rules)?.group(1);
    expect(copying, isNot(contains('<include')));
    // Everything Android would copy, also what isn't there today
    for (final place in ['root', 'file', 'database', 'sharedpref']) {
      expect(copying, contains('<exclude domain="$place" path="."/>'));
      expect(copying, contains('<exclude domain="device_$place" path="."/>'));
    }
    expect(copying, contains('<exclude domain="external" path="."/>'));
  });
}
