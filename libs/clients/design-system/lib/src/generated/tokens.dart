// GENERATED from libs/shared/design-tokens: change the JSON files there and run
// `pnpm nx tokens-generate design-tokens`.
// dart format off
// ignore_for_file: type=lint

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Colours by role. Components read them from the theme: `context.colors`.
@immutable
final class const AppColors({
  /// The page itself: all of it without a sky, its lower end with one
  required final Color background,
  /// Main text and icons
  required final Color text,
  /// Secondary text: labels, units, amounts
  required final Color textSoft,
  /// Cards
  required final Color surface,
  /// Thin lines between rows
  required final Color divider,
  /// The bar with the main destinations
  required final Color navigation,
  /// The main action of a screen
  required final Color accent,
  /// Text and icons on accent
  required final Color onAccent,
  /// The lower edge of an accent button, which makes it look raised
  required final Color accentEdge,
  /// The chosen one of several: a segment, a day
  required final Color selected,
  /// Text and icons on selected
  required final Color onSelected,
  /// Quiet buttons on a card
  required final Color control,
  /// Quiet buttons and days with entries, directly on the background
  required final Color controlOnBackground,
  /// Inside of a text field
  required final Color input,
  /// The groove a segmented control sits in
  required final Color well,
  /// Edge of grooves and bars. Decoration only: too faint to carry meaning
  required final Color outline,
  /// Lines that must be seen: borders of text fields, days without entries
  required final Color outlineStrong,
  /// What went wrong: its icon and the border around it. The words are in the colour of text
  required final Color error,
  /// Protein
  required final Color protein,
  /// Carbohydrates
  required final Color carbs,
  /// Fat
  required final Color fat,
  /// Fibre
  required final Color fibre,
  /// Calories of foods without nutrient details
  required final Color unknownNutrients,
  /// Burned calories, as a dot or a text mark
  required final Color burned,
  /// Start of the gradient of the burned arc
  required final Color burnedStart,
  /// End of the gradient of the burned arc
  required final Color burnedEnd,
  /// The rest of an arc, still to be filled. Decoration only: the numbers say the same
  required final Color track,
  /// Behind the coloured parts of arcs and bars
  required final Color groove,
  /// Ring that separates a coloured arc from a light sky
  required final Color rim,
  /// Stripes over whatever is past the goal
  required final Color stripe,
  /// The dotted line between eaten and burned: the deficit or the surplus
  required final Color balance,
  /// Laid over the sky on screens with cards near the top, which would be hard to read otherwise
  required final Color veil,
}) {
  static const dark = AppColors(
    background: Color(0xFF07101A),
    text: Color(0xFFFFFFFF),
    textSoft: Color(0xFFD5DDE6),
    surface: Color(0x17FFFFFF),
    divider: Color(0x1FFFFFFF),
    navigation: Color(0x99050911),
    accent: Color(0xFFFFD596),
    onAccent: Color(0xFF3A2205),
    accentEdge: Color(0xFFC48A45),
    selected: Color(0xFFFFFFFF),
    onSelected: Color(0xFF0A3D55),
    control: Color(0x24FFFFFF),
    controlOnBackground: Color(0x24FFFFFF),
    input: Color(0x6B050911),
    well: Color(0x6B050911),
    outline: Color(0x33FFFFFF),
    outlineStrong: Color(0x99FFFFFF),
    error: Color(0xFFFFB4AB),
    protein: Color(0xFFF990C4),
    carbs: Color(0xFFF5DA75),
    fat: Color(0xFF7CB9F8),
    fibre: Color(0xFF6DC97D),
    unknownNutrients: Color(0x8CFFFFFF),
    burned: Color(0xFFFF5A3C),
    burnedStart: Color(0xFFFF7D48),
    burnedEnd: Color(0xFFFF4338),
    track: Color(0x57FFFFFF),
    groove: Color(0x80050911),
    rim: Color(0x00050911),
    stripe: Color(0xA8050911),
    balance: Color(0xBFFFFFFF),
    veil: Color(0x3D050911),
  );

  static const darkPlain = AppColors(
    background: Color(0xFF0B0C0F),
    text: Color(0xFFF2F3F5),
    textSoft: Color(0xFFA0A5AC),
    surface: Color(0xFF15171B),
    divider: Color(0xFF24272C),
    navigation: Color(0xFF0B0C0F),
    accent: Color(0xFFFFD596),
    onAccent: Color(0xFF3A2205),
    accentEdge: Color(0xFFC48A45),
    selected: Color(0xFFF2F3F5),
    onSelected: Color(0xFF0B0C0F),
    control: Color(0xFF1F2227),
    controlOnBackground: Color(0xFF1F2227),
    input: Color(0xFF0B0C0F),
    well: Color(0xFF0B0C0F),
    outline: Color(0xFF2C2F35),
    outlineStrong: Color(0xFF7A7F87),
    error: Color(0xFFFFB4AB),
    protein: Color(0xFFF990C4),
    carbs: Color(0xFFF5DA75),
    fat: Color(0xFF7CB9F8),
    fibre: Color(0xFF6DC97D),
    unknownNutrients: Color(0x8CFFFFFF),
    burned: Color(0xFFFF5A3C),
    burnedStart: Color(0xFFFF7D48),
    burnedEnd: Color(0xFFFF4338),
    track: Color(0xFF3D4148),
    groove: Color(0xFF0B0C0F),
    rim: Color(0x00050911),
    stripe: Color(0xB30B0C0F),
    balance: Color(0xFF8D929A),
    veil: Color(0x3D050911),
  );

  static const light = AppColors(
    background: Color(0xFFF5F9FB),
    text: Color(0xFF13202E),
    textSoft: Color(0xFF435362),
    surface: Color(0xB3FFFFFF),
    divider: Color(0x1A13202E),
    navigation: Color(0xDBFFFFFF),
    accent: Color(0xFFFFC45C),
    onAccent: Color(0xFF3A2205),
    accentEdge: Color(0xFFD3912F),
    selected: Color(0xFF13202E),
    onSelected: Color(0xFFFFFFFF),
    control: Color(0x1413202E),
    controlOnBackground: Color(0x9EFFFFFF),
    input: Color(0xE6FFFFFF),
    well: Color(0x1413202E),
    outline: Color(0x2413202E),
    outlineStrong: Color(0x9413202E),
    error: Color(0xFFA3190E),
    protein: Color(0xFFCC3D98),
    carbs: Color(0xFFD69C00),
    fat: Color(0xFF2A74CC),
    fibre: Color(0xFF1F8A4C),
    unknownNutrients: Color(0x8513202E),
    burned: Color(0xFFD93A1F),
    burnedStart: Color(0xFFE8602A),
    burnedEnd: Color(0xFFCF2A1A),
    track: Color(0x5713202E),
    groove: Color(0xD9FFFFFF),
    rim: Color(0xD9FFFFFF),
    stripe: Color(0xB8FFFFFF),
    balance: Color(0x9913202E),
    veil: Color(0x3DFFFFFF),
  );

  static const lightPlain = AppColors(
    background: Color(0xFFF3F4F6),
    text: Color(0xFF13202E),
    textSoft: Color(0xFF55606C),
    surface: Color(0xFFFFFFFF),
    divider: Color(0xFFE8EBEE),
    navigation: Color(0xFFFFFFFF),
    accent: Color(0xFFFFC45C),
    onAccent: Color(0xFF3A2205),
    accentEdge: Color(0xFFD3912F),
    selected: Color(0xFF13202E),
    onSelected: Color(0xFFFFFFFF),
    control: Color(0x1413202E),
    controlOnBackground: Color(0xFFFFFFFF),
    input: Color(0xE6FFFFFF),
    well: Color(0x1413202E),
    outline: Color(0x2413202E),
    outlineStrong: Color(0x9413202E),
    error: Color(0xFFA3190E),
    protein: Color(0xFFCC3D98),
    carbs: Color(0xFFD69C00),
    fat: Color(0xFF2A74CC),
    fibre: Color(0xFF1F8A4C),
    unknownNutrients: Color(0x8513202E),
    burned: Color(0xFFD93A1F),
    burnedStart: Color(0xFFE8602A),
    burnedEnd: Color(0xFFCF2A1A),
    track: Color(0x5713202E),
    groove: Color(0xFFFFFFFF),
    rim: Color(0xFFFFFFFF),
    stripe: Color(0xB8FFFFFF),
    balance: Color(0x9913202E),
    veil: Color(0x3DFFFFFF),
  );

  /// Every colour by the name of its role, for the playground
  Map<String, Color> get byRole => {
    'background': background,
    'text': text,
    'textSoft': textSoft,
    'surface': surface,
    'divider': divider,
    'navigation': navigation,
    'accent': accent,
    'onAccent': onAccent,
    'accentEdge': accentEdge,
    'selected': selected,
    'onSelected': onSelected,
    'control': control,
    'controlOnBackground': controlOnBackground,
    'input': input,
    'well': well,
    'outline': outline,
    'outlineStrong': outlineStrong,
    'error': error,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
    'fibre': fibre,
    'unknownNutrients': unknownNutrients,
    'burned': burned,
    'burnedStart': burnedStart,
    'burnedEnd': burnedEnd,
    'track': track,
    'groove': groove,
    'rim': rim,
    'stripe': stripe,
    'balance': balance,
    'veil': veil,
  };

  /// The colours on the way from one theme to another
  static AppColors lerp(AppColors a, AppColors b, double t) => AppColors(
    background: Color.lerp(a.background, b.background, t)!,
    text: Color.lerp(a.text, b.text, t)!,
    textSoft: Color.lerp(a.textSoft, b.textSoft, t)!,
    surface: Color.lerp(a.surface, b.surface, t)!,
    divider: Color.lerp(a.divider, b.divider, t)!,
    navigation: Color.lerp(a.navigation, b.navigation, t)!,
    accent: Color.lerp(a.accent, b.accent, t)!,
    onAccent: Color.lerp(a.onAccent, b.onAccent, t)!,
    accentEdge: Color.lerp(a.accentEdge, b.accentEdge, t)!,
    selected: Color.lerp(a.selected, b.selected, t)!,
    onSelected: Color.lerp(a.onSelected, b.onSelected, t)!,
    control: Color.lerp(a.control, b.control, t)!,
    controlOnBackground: Color.lerp(a.controlOnBackground, b.controlOnBackground, t)!,
    input: Color.lerp(a.input, b.input, t)!,
    well: Color.lerp(a.well, b.well, t)!,
    outline: Color.lerp(a.outline, b.outline, t)!,
    outlineStrong: Color.lerp(a.outlineStrong, b.outlineStrong, t)!,
    error: Color.lerp(a.error, b.error, t)!,
    protein: Color.lerp(a.protein, b.protein, t)!,
    carbs: Color.lerp(a.carbs, b.carbs, t)!,
    fat: Color.lerp(a.fat, b.fat, t)!,
    fibre: Color.lerp(a.fibre, b.fibre, t)!,
    unknownNutrients: Color.lerp(a.unknownNutrients, b.unknownNutrients, t)!,
    burned: Color.lerp(a.burned, b.burned, t)!,
    burnedStart: Color.lerp(a.burnedStart, b.burnedStart, t)!,
    burnedEnd: Color.lerp(a.burnedEnd, b.burnedEnd, t)!,
    track: Color.lerp(a.track, b.track, t)!,
    groove: Color.lerp(a.groove, b.groove, t)!,
    rim: Color.lerp(a.rim, b.rim, t)!,
    stripe: Color.lerp(a.stripe, b.stripe, t)!,
    balance: Color.lerp(a.balance, b.balance, t)!,
    veil: Color.lerp(a.veil, b.veil, t)!,
  );
}

/// The parts of a day that have a sky of their own
enum Daytime { morning, midday, evening, night }

/// A sky: colours from top to bottom, and the glow of the sun or the moon
@immutable
final class const AppSky({
  /// One colour for each of the [stops]
  required final List<Color> colors,

  /// The colour in the centre of the glow, which fades out towards its edge
  required final Color glow,

  /// `x` is a share of the width, `y` is in logical pixels
  required final ({double x, double y}) glowCenter,

  /// How far the glow reaches from its centre
  required final Size glowSize,
}) {
  /// Where the colours sit, in logical pixels from the top
  static const stops = [0.0, 220.0, 450.0, 760.0];

  static const Map<Daytime, AppSky> dark = {
    Daytime.morning: AppSky(
      colors: [Color(0xFF1D4A6C), Color(0xFF5B4A75), Color(0xFF6F4232), Color(0xFF120F1A)],
      glow: Color(0x21F9B879),
      glowCenter: (x: 0.15, y: 435.0),
      glowSize: Size(310.0, 225.0),
    ),
    Daytime.midday: AppSky(
      colors: [Color(0xFF09597D), Color(0xFF004A5F), Color(0xFF072A3B), Color(0xFF07101A)],
      glow: Color(0x5C87DCF3),
      glowCenter: (x: 0.82, y: -30.0),
      glowSize: Size(360.0, 255.0),
    ),
    Daytime.evening: AppSky(
      colors: [Color(0xFF20204C), Color(0xFF5B275F), Color(0xFF7E302D), Color(0xFF120C1C)],
      glow: Color(0x33F9966E),
      glowCenter: (x: 0.85, y: 430.0),
      glowSize: Size(320.0, 215.0),
    ),
    Daytime.night: AppSky(
      colors: [Color(0xFF10132C), Color(0xFF1A1E3E), Color(0xFF191731), Color(0xFF060911)],
      glow: Color(0x3DBCABF1),
      glowCenter: (x: 0.77, y: 0.0),
      glowSize: Size(250.0, 205.0),
    ),
  };

  static const Map<Daytime, AppSky> light = {
    Daytime.morning: AppSky(
      colors: [Color(0xFFBFDFF2), Color(0xFFE0DAF1), Color(0xFFFDE3D3), Color(0xFFFAF6F3)],
      glow: Color(0x99FFD69E),
      glowCenter: (x: 0.15, y: 435.0),
      glowSize: Size(310.0, 225.0),
    ),
    Daytime.midday: AppSky(
      colors: [Color(0xFFA6DAF1), Color(0xFFCDEDF8), Color(0xFFE6F6FB), Color(0xFFF5F9FB)],
      glow: Color(0xBFFFFFFF),
      glowCenter: (x: 0.82, y: -30.0),
      glowSize: Size(360.0, 255.0),
    ),
    Daytime.evening: AppSky(
      colors: [Color(0xFFCDC5EF), Color(0xFFEFCFE5), Color(0xFFFFDCCB), Color(0xFFFBF5F2)],
      glow: Color(0x80FFBE96),
      glowCenter: (x: 0.85, y: 430.0),
      glowSize: Size(320.0, 215.0),
    ),
    Daytime.night: AppSky(
      colors: [Color(0xFFBCC6EA), Color(0xFFD3D9F2), Color(0xFFE4E7F6), Color(0xFFF4F5FA)],
      glow: Color(0x99FFFFFF),
      glowCenter: (x: 0.77, y: 0.0),
      glowSize: Size(250.0, 205.0),
    ),
  };
}

/// Distances inside and between components
abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  /// Inside a card
  static const lg = 16.0;
  /// Left and right of a page
  static const xl = 20.0;
  /// Between the sections of a page
  static const xxl = 24.0;
}

/// Rounding of corners. Buttons are fully round, so they need none of these
abstract final class AppRadii {
  /// Small things inside a card
  static const small = 12.0;
  static const card = 22.0;
  /// Panels that slide in from the bottom
  static const sheet = 28.0;
}

/// Text styles by role. They have no colour: text takes it from its surroundings
abstract final class AppTextStyles {
  /// The one number a screen is about
  static const display = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 80.0,
    fontWeight: FontWeight.w200,
    letterSpacing: -2.4,
    height: 1.0,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// A big number to type or to change
  static const displaySmall = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 54.0,
    fontWeight: FontWeight.w200,
    letterSpacing: -1.08,
    height: 1.1111,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// Name of a screen
  static const title = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 30.0,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.3,
    height: 1.2,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// The number a form is about, such as a goal
  static const figureLarge = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 28.0,
    fontWeight: FontWeight.w300,
    letterSpacing: 0.0,
    height: 1.2143,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// Key numbers next to the main one
  static const figure = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 22.0,
    fontWeight: FontWeight.w300,
    letterSpacing: 0.0,
    height: 1.2727,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// Name of a section or a card
  static const heading = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 18.0,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.0,
    height: 1.3333,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// Main buttons
  static const button = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 17.0,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.0,
    height: 1.4118,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// What people type into a form
  static const field = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 17.0,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.0,
    height: 1.2941,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// Default text
  static const body = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 15.0,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.0,
    height: 1.3333,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// Default text that stands out: names, small buttons
  static const bodyStrong = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 15.0,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.0,
    height: 1.3333,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// Units, amounts, explanations
  static const label = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 13.0,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.0,
    height: 1.3846,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// Labels that stand out
  static const labelStrong = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 13.0,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.0,
    height: 1.3846,
    leadingDistribution: TextLeadingDistribution.even,
  );
  /// The smallest text: days of the week, tabs
  static const caption = TextStyle(
    package: 'fitadel_design_system',
    fontFamily: 'Manrope',
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.0,
    height: 1.3333,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// Every text style by the name of its role, for the playground
  static const byRole = {
    'display': display,
    'displaySmall': displaySmall,
    'title': title,
    'figureLarge': figureLarge,
    'figure': figure,
    'heading': heading,
    'button': button,
    'field': field,
    'body': body,
    'bodyStrong': bodyStrong,
    'label': label,
    'labelStrong': labelStrong,
    'caption': caption,
  };
}
