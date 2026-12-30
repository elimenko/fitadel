import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Flutter says nothing about a missing word and shows the English one
  test('every language has every word', () {
    final missing = File('lib/l10n/generated/untranslated.json');

    expect(jsonDecode(missing.readAsStringSync()), isEmpty);
  });
}
