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

  /// Whether this person has set letters so large that what stands side by side
  /// needs to go below each other
  bool get hasLargeText => MediaQuery.textScalerOf(this).scale(10) > 14;
}

/// The height of small buttons. The area that reacts to a finger is always at
/// least 48.
const _control = 44.0;

/// The theme of the app. Material's own widgets get our look too: buttons,
/// cards, rows, fields, dialogs. So use them wherever one fits, without
/// styling it, and one of our components only where Material has none.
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

  const button = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(_control, _control)),
    padding: WidgetStatePropertyAll(.symmetric(horizontal: AppSpacing.lg)),
    textStyle: WidgetStatePropertyAll(AppTextStyles.bodyStrong),
  );
  OutlineInputBorder fieldBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: .circular(AppRadii.small),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    brightness: brightness,
    // The same sizes in a browser on a computer as on a phone
    visualDensity: .standard,
    materialTapTargetSize: .padded,
    colorScheme: (dark ? const ColorScheme.dark() : const ColorScheme.light())
        .copyWith(
          primary: colors.accent,
          onPrimary: colors.onAccent,
          secondary: colors.selected,
          onSecondary: colors.onSelected,
          secondaryContainer: colors.control,
          onSecondaryContainer: colors.text,
          surface: colors.background,
          onSurface: colors.text,
          onSurfaceVariant: colors.textSoft,
          surfaceContainerLow: raised,
          surfaceContainer: raised,
          surfaceContainerHigh: raised,
          surfaceContainerHighest: raised,
          outline: colors.outlineStrong,
          outlineVariant: colors.outline,
          error: colors.error,
        ),
    scaffoldBackgroundColor: colors.background,
    iconTheme: IconThemeData(color: colors.text, size: 24),
    dividerTheme: DividerThemeData(
      color: colors.divider,
      thickness: 1,
      space: 1,
    ),
    cardTheme: CardThemeData(
      color: colors.surface,
      elevation: 0,
      margin: .zero,
      clipBehavior: .antiAlias,
      shape: RoundedRectangleBorder(borderRadius: .circular(AppRadii.card)),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const .symmetric(horizontal: AppSpacing.lg),
      minTileHeight: 56,
      minVerticalPadding: AppSpacing.sm,
      minLeadingWidth: 0,
      horizontalTitleGap: AppSpacing.md,
      iconColor: colors.textSoft,
      titleTextStyle: AppTextStyles.bodyStrong.copyWith(color: colors.text),
      subtitleTextStyle: AppTextStyles.label.copyWith(color: colors.textSoft),
      leadingAndTrailingTextStyle: AppTextStyles.body.copyWith(
        color: colors.text,
        // So that the numbers of a list line up
        fontFeatures: const [.tabularFigures()],
      ),
    ),
    filledButtonTheme: const FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button.copyWith(
        foregroundColor: WidgetStatePropertyAll(colors.text),
        side: WidgetStatePropertyAll(BorderSide(color: colors.outlineStrong)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: button.copyWith(
        foregroundColor: WidgetStatePropertyAll(colors.text),
        // Nothing is drawn around these words, so they need less room
        padding: const WidgetStatePropertyAll(
          .symmetric(horizontal: AppSpacing.md),
        ),
      ),
    ),
    iconButtonTheme: const IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(_control, _control)),
        iconSize: WidgetStatePropertyAll(20),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.input,
      contentPadding: const .all(AppSpacing.md),
      hintStyle: AppTextStyles.body.copyWith(color: colors.textSoft),
      prefixIconColor: colors.textSoft,
      suffixIconColor: colors.textSoft,
      enabledBorder: fieldBorder(colors.outlineStrong),
      focusedBorder: fieldBorder(colors.text, width: 2),
      errorBorder: fieldBorder(colors.error),
      focusedErrorBorder: fieldBorder(colors.error, width: 2),
      // The border says it in colour. These words lie outside the field, where
      // the colour of errors can't be read well enough.
      errorStyle: AppTextStyles.label.copyWith(color: colors.text),
      errorMaxLines: 3,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.text,
      selectionColor: colors.text.withValues(alpha: 0.25),
      selectionHandleColor: colors.accent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: 0,
      backgroundColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? colors.text
              : colors.textSoft,
          size: 22,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppTextStyles.caption.copyWith(
                color: colors.text,
                fontWeight: .w700,
              )
            : AppTextStyles.caption.copyWith(color: colors.textSoft),
      ),
    ),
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
