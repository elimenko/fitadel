import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// What lies behind the content of a page. People choose it for themselves, in
/// the dark and in the light theme.
enum BackgroundStyle { sky, plain }

/// What our components read from the theme, next to Material's own values
@immutable
class const AppTheme({
  required final AppColors colors,

  /// The skies behind a page, or null when the background is plain
  final Map<Daytime, AppSky>? skies,
}) extends ThemeExtension<AppTheme> {
  @override
  AppTheme copyWith({AppColors? colors, Map<Daytime, AppSky>? skies}) =>
      AppTheme(colors: colors ?? this.colors, skies: skies ?? this.skies);

  @override
  AppTheme lerp(AppTheme? other, double t) => other == null
      ? this
      : AppTheme(
          colors: AppColors.lerp(colors, other.colors, t),
          skies: t < 0.5 ? skies : other.skies,
        );
}

extension AppThemeContext on BuildContext {
  AppTheme get _theme => Theme.of(this).extension<AppTheme>()!;

  AppColors get colors => _theme.colors;

  Map<Daytime, AppSky>? get skies => _theme.skies;
}

/// The theme of the app. Material's own widgets get our colours and text styles
/// too, so that a dialog or a menu looks like the rest.
ThemeData buildAppTheme(Brightness brightness, BackgroundStyle background) {
  final dark = brightness == .dark;
  final theme = switch (background) {
    .sky => AppTheme(
      colors: dark ? .dark : .light,
      skies: dark ? AppSky.dark : AppSky.light,
    ),
    .plain => AppTheme(colors: dark ? .darkPlain : .lightPlain),
  };
  final colors = theme.colors;
  // Cards are see-through on a sky, but a dialog or a menu must cover what is
  // below it
  final raised = Color.alphaBlend(colors.surface, colors.background);

  return ThemeData(
    brightness: brightness,
    colorScheme: (dark ? const ColorScheme.dark() : const ColorScheme.light())
        .copyWith(
          primary: colors.accent,
          onPrimary: colors.onAccent,
          secondary: colors.selected,
          onSecondary: colors.onSelected,
          surface: colors.background,
          onSurface: colors.text,
          onSurfaceVariant: colors.textSoft,
          surfaceContainerLow: raised,
          surfaceContainer: raised,
          surfaceContainerHigh: raised,
          surfaceContainerHighest: raised,
          outline: colors.outlineStrong,
          outlineVariant: colors.outline,
        ),
    scaffoldBackgroundColor: colors.background,
    dividerColor: colors.divider,
    fontFamily: AppTextStyles.body.fontFamily,
    textTheme: const TextTheme(
      displayLarge: AppTextStyles.display,
      displayMedium: AppTextStyles.displaySmall,
      headlineMedium: AppTextStyles.title,
      titleLarge: AppTextStyles.heading,
      titleMedium: AppTextStyles.bodyStrong,
      bodyLarge: AppTextStyles.body,
      bodyMedium: AppTextStyles.body,
      bodySmall: AppTextStyles.label,
      labelLarge: AppTextStyles.button,
      labelSmall: AppTextStyles.caption,
    ).apply(bodyColor: colors.text, displayColor: colors.text),
    extensions: [theme],
  );
}
