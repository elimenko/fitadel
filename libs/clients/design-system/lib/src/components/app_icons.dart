import 'package:flutter/widgets.dart';
import 'package:path_parsing/path_parsing.dart';

/// The icons of the app: thin lines with round ends, in a box of 24 x 24. Each
/// one is the `d` of an SVG path.
enum AppIcons(final String _data) {
  // Meals
  breakfast(
    'M3 18h18M7 18a5 5 0 0 1 10 0M12 6v3M5.5 10.5l1.6 1.6M18.5 10.5l-1.6 1.6',
  ),
  lunch(
    'M8 12a4 4 0 1 0 8 0a4 4 0 1 0-8 0M12 3.5v2M12 18.5v2M3.5 12h2M18.5 12h2 '
    'M6 6l1.4 1.4M16.6 16.6L18 18M18 6l-1.4 1.4M7.4 16.6L6 18',
  ),
  dinner('M19.5 14.2A7.8 7.8 0 0 1 9.8 4.5a7.8 7.8 0 1 0 9.7 9.7z'),
  snack(
    'M12 8.2c-2.2-1.9-6.2-1.2-6.2 3.6 0 4.2 2.6 8 4.7 8 .7 0 1-.3 1.5-.3 '
    's.8.3 1.5.3c2.1 0 4.7-3.8 4.7-8 0-4.8-4-5.5-6.2-3.6z '
    'M12 8.2c0-2 .9-3.5 2.7-4.2',
  ),

  // Destinations
  diary('M5.5 3.5h13v17h-13zM9.8 8.8h4.4M9.8 13h4.4'),
  goals(
    'M3.3 12a8.7 8.7 0 1 0 17.4 0a8.7 8.7 0 1 0-17.4 0 '
    'M8.7 12a3.3 3.3 0 1 0 6.6 0a3.3 3.3 0 1 0-6.6 0',
  ),
  settings(
    'M3.3 7.6h9.8M17.5 7.6h3.2M3.3 16.4h3.2M10.9 16.4h9.8 '
    'M13.1 7.6a2.2 2.2 0 1 0 4.4 0a2.2 2.2 0 1 0-4.4 0 '
    'M6.5 16.4a2.2 2.2 0 1 0 4.4 0a2.2 2.2 0 1 0-4.4 0',
  ),

  // Actions
  add('M12 5v14M5 12h14'),
  remove('M5 12h14'),
  done('M4.8 12.6l4.8 4.8 9.6-10.8'),
  close('M6 6l12 12M18 6L6 18'),
  edit('M3.4 20.6l1-4.8L16.1 4.1l3.8 3.8L8.2 19.6z'),
  next('M8.6 4.3l7.7 7.7-7.7 7.7'),
  search(
    'M4.2 10.8a6.6 6.6 0 1 0 13.2 0a6.6 6.6 0 1 0-13.2 0M15.8 15.8l4.6 4.6',
  ),
  scan(
    'M3 8V5h3M18 5h3v3M21 16v3h-3M6 19H3v-3 '
    'M7.5 9v6M10.5 9v6M13.5 9v6M16.5 9v6',
  ),
  calendar(
    'M6.6 4.8h10.8a3 3 0 0 1 3 3v9.6a3 3 0 0 1-3 3H6.6a3 3 0 0 1-3-3V7.8 '
    'a3 3 0 0 1 3-3zM3.6 9.6h16.8M8.4 2.4v4.8M15.6 2.4v4.8',
  );

  static final _outlines = <AppIcons, Path>{};

  Path get _outline => _outlines[this] ??= () {
    final builder = _PathBuilder();
    writeSvgPathDataToPath(_data, builder);
    return builder.path;
  }();
}

class _PathBuilder() extends PathProxy {
  final path = Path();

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void close() => path.close();
}

/// Shows one of the [AppIcons]. As with Material's `Icon`, size and colour come
/// from what is around it, such as a button.
///
/// Screen readers skip it: the button or the text next to it has the words.
class const AppIcon(
  final AppIcons icon, {
  final double? size,

  /// Thickness of the lines, the same at every size
  final double weight = 1.6,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size!;
    // Keeps its size in the middle of a bigger box, such as the one that a text
    // field has for it
    return SizedBox.square(
      dimension: side,
      child: Center(
        child: CustomPaint(
          size: Size.square(side),
          painter: _IconPainter(icon, theme.color!, weight),
        ),
      ),
    );
  }
}

class const _IconPainter(
  final AppIcons icon,
  final Color color,
  final double weight,
) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas
      ..scale(scale)
      ..drawPath(
        icon._outline,
        Paint()
          ..color = color
          ..style = .stroke
          ..strokeWidth = weight / scale
          ..strokeCap = .round
          ..strokeJoin = .round,
      );
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.icon != icon || old.color != color || old.weight != weight;
}
