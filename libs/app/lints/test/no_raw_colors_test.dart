// The loader runs the methods whose name starts with test_
// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:fitadel_lints/src/no_raw_colors.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() => defineReflectiveTests(NoRawColorsTest));
}

// Small stand-ins for the classes of Flutter
const _flutter = '''
class Color {
  const Color(int value);
  const Color.fromARGB(int a, int r, int g, int b);
  static Color? lerp(Color? a, Color? b, double t) => a;
}

class Colors {
  static const red = Color(1);
  static const transparent = Color(0);
}

class Theme {
  const Theme(this.accent);
  final Color accent;
}
''';

@reflectiveTest
class NoRawColorsTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = NoRawColors();
    newPackage('flutter').addFile('lib/widgets.dart', _flutter);
    super.setUp();
  }

  /// Checks code that uses Flutter. [raw] is the part to report, if any.
  Future<void> _check(String code, {String? raw}) {
    final file = "import 'package:flutter/widgets.dart';\n\n$code\n";
    return assertDiagnostics(file, [
      if (raw != null) lint(file.indexOf(raw), raw.length),
    ]);
  }

  Future<void> test_color_from_number() =>
      _check('final a = Color(0xFFFF0000);', raw: 'Color(0xFFFF0000)');

  Future<void> test_color_from_parts() => _check(
    'final a = Color.fromARGB(255, 255, 0, 0);',
    raw: 'Color.fromARGB(255, 255, 0, 0)',
  );

  Future<void> test_color_with_dot_shorthand() => _check(
    'const Color a = .fromARGB(255, 255, 0, 0);',
    raw: '.fromARGB(255, 255, 0, 0)',
  );

  Future<void> test_ready_made_color() =>
      _check('final a = Colors.red;', raw: 'Colors.red');

  Future<void> test_ready_made_color_with_import_prefix() async {
    const file = '''
import 'package:flutter/widgets.dart' as widgets;

final a = widgets.Colors.red;
''';
    await assertDiagnostics(file, [
      lint(file.indexOf('widgets.Colors.red'), 'widgets.Colors.red'.length),
    ]);
  }

  Future<void> test_transparent_is_fine() =>
      _check('final a = Colors.transparent;');

  Future<void> test_color_of_the_theme_is_fine() =>
      _check('Color? a(Theme b) => Color.lerp(b.accent, b.accent, 0.5);');
}
