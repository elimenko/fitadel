/// Can people read it? Every colour is measured on everything it is meant to be
/// used on, at the worst point of every sky (WCAG 2.2, 1.4.3 and 1.4.11).
library;

import 'dart:math';

import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/contrast.dart';
import 'support/sky_at.dart';

final Map<String, ThemeData> _themes = {
  'dark': buildAppTheme(.dark, .sky),
  'dark plain': buildAppTheme(.dark, .plain),
  'light': buildAppTheme(.light, .sky),
  'light plain': buildAppTheme(.light, .plain),
};

/// Everything that can lie under a colour in a theme
class _Places(final AppTheme theme) {
  /// The page between two heights: every colour of its skies, or its only one
  Set<Color> page({double from = 24, double to = 860}) => switch (theme.skies) {
    null => {theme.colors.background},
    final skies => {
      for (final sky in skies.values)
        for (var y = from; y <= to; y += 10)
          for (var x = 0.0; x <= 390; x += 15) skyAt(sky, Offset(x, y), 390),
    },
  };

  Set<Color> on(Color color, Set<Color> places) => {
    for (final place in places) Color.alphaBlend(color, place),
  };

  AppColors get _colors => theme.colors;

  /// The sun shines into the header at midday, so only main text goes there
  late final Set<Color> belowHeader = page(from: 110);

  late final Set<Color> dimmedPage = on(_colors.veil, page());

  /// Between the midday sun and the light above the morning's horizon. In a
  /// browser the page has no status bar, so the logo begins higher there.
  late final Set<Color> logo = on(_colors.veil, page(from: 160, to: 320));

  /// In the lower part of a page, or below the header of a dimmed one
  late final Set<Color> cards = on(_colors.surface, {
    ...page(from: 500),
    ...on(_colors.veil, belowHeader),
  });

  late final Set<Color> wells = on(_colors.well, {...belowHeader, ...cards});

  /// Behind the coloured parts of arcs and bars
  late final Set<Color> grooves = on(_colors.groove, belowHeader);

  late final Set<Color> navigation = on(_colors.navigation, page(from: 500));
}

void main() {
  for (final MapEntry(key: name, value: theme) in _themes.entries) {
    group('$name theme', () {
      final appTheme = theme.extension<AppTheme>()!;
      final colors = appTheme.colors;
      final places = _Places(appTheme);

      void check(String what, Color color, Set<Color> under, double minimum) {
        test('$what has a contrast of $minimum', () {
          final lowest = under
              .map((place) => contrast(Color.alphaBlend(color, place), place))
              .reduce(min);
          expect(lowest, greaterThanOrEqualTo(minimum));
        });
      }

      const text = 4.5;
      final cards = places.cards;
      final fields = places.on(colors.input, cards);
      final navigation = places.navigation;
      check('text on the page', colors.text, places.page(), text);
      check('text on cards', colors.text, cards, text);
      check('text in a field', colors.text, fields, text);
      check(
        'text in a field on the page',
        colors.text,
        places.on(colors.input, places.belowHeader),
        text,
      );
      check('text in a well', colors.text, places.wells, text);
      check('text in the navigation', colors.text, navigation, text);
      check(
        'text on a control on a card',
        colors.text,
        places.on(colors.control, cards),
        text,
      );
      check(
        'text on a control on the page',
        colors.text,
        places.on(colors.controlOnBackground, places.belowHeader),
        text,
      );
      check(
        'soft text below the header',
        colors.textSoft,
        places.belowHeader,
        text,
      );
      check(
        'soft text on a dimmed page',
        colors.textSoft,
        places.dimmedPage,
        text,
      );
      check('soft text on cards', colors.textSoft, cards, text);
      check('soft text in a field', colors.textSoft, fields, text);
      check('soft text in the navigation', colors.textSoft, navigation, text);
      // Material's dialogs and menus. They hide what is behind them.
      final dialog = theme.colorScheme.surfaceContainerHigh;
      test('a dialog is opaque', () => expect(dialog.a, 1));
      check('text in a dialog', colors.text, {dialog}, text);
      check('soft text in a dialog', colors.textSoft, {dialog}, text);
      check('text on accent', colors.onAccent, {colors.accent}, text);
      check('text on selected', colors.onSelected, {colors.selected}, text);

      // Not here: outline and track, which only decorate
      const graphic = 3.0;
      // A yellow dark enough for 3:1 on white is brown, and looks like the
      // green of fibre to people who can't see red. So the bar of carbs has
      // the amount written beside it, or is only there to decorate.
      final carbs = name.startsWith('light') ? 2.2 : graphic;
      for (final (what, color, minimum) in [
        ('protein', colors.protein, graphic),
        ('carbs', colors.carbs, carbs),
        ('fat', colors.fat, graphic),
        ('fibre', colors.fibre, graphic),
        ('unknown nutrients', colors.unknownNutrients, graphic),
      ]) {
        check('$what in an arc or a bar', color, places.grooves, minimum);
        check('$what on cards', color, cards, minimum);
      }
      for (final (what, color) in [
        ('burned', colors.burned),
        ('the start of the burned arc', colors.burnedStart),
        ('the end of the burned arc', colors.burnedEnd),
      ]) {
        check(what, color, places.grooves, graphic);
      }
      // Not its inner arc: the outer one is enough to see the logo
      check('the logo', colors.burned, places.logo, graphic);
      check('balance', colors.balance, places.belowHeader, graphic);
      check(
        'strong outline on the page',
        colors.outlineStrong,
        places.belowHeader,
        graphic,
      );
      check('strong outline on cards', colors.outlineStrong, cards, graphic);
      check('error on the page', colors.error, places.belowHeader, graphic);
      check('error on cards', colors.error, cards, graphic);
      check('selected in a well', colors.selected, places.wells, graphic);
    });
  }
}
