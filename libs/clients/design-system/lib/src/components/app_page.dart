import 'package:fitadel_design_system/src/app_background.dart';
import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/components/page_header.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A page that scrolls together with the sky behind it
class const AppPage({
  required final Daytime daytime,

  /// The sections of the page, from top to bottom
  required final List<Widget> children,

  /// The name of the page, and buttons that belong to all of it
  final PageHeader? header,

  /// For a page with cards near its top, see [AppBackground]
  final bool dimmed = false,

  /// Between the sections
  final double spacing = AppSpacing.xxl,

  /// For a page with little on it: sits at the lower end of the screen. When
  /// that is too low, it comes after the sections and scrolls with them.
  final Widget? footer,

  /// Stays in place while the page scrolls
  final Widget? bottomBar,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: _systemBars(context),
    child: Scaffold(
      bottomNavigationBar: bottomBar,
      body: _ReadableStatusBar(
        child: LayoutBuilder(
          builder: (context, screen) => SingleChildScrollView(
            child: ConstrainedBox(
              // The sky fills the screen behind a short page too
              constraints: BoxConstraints(minHeight: screen.maxHeight),
              child: AppBackground(
                daytime: daytime,
                dimmed: dimmed,
                child: SafeArea(
                  bottom: bottomBar == null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: _edge),
                    child: Column(
                      mainAxisSize: .min,
                      mainAxisAlignment: .spaceBetween,
                      crossAxisAlignment: .stretch,
                      spacing: spacing,
                      children: [
                        Column(
                          crossAxisAlignment: .stretch,
                          spacing: spacing,
                          children: [
                            ?header,
                            for (final child in children)
                              Padding(padding: _sides, child: child),
                          ],
                        ),
                        if (footer case final footer?)
                          Padding(padding: _sides, child: footer),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// Between the content and the upper and lower end of the page
  static const double _edge = AppSpacing.xxl;

  static const _sides = EdgeInsets.symmetric(horizontal: AppSpacing.xl);

  /// The clock at the top of the phone and its buttons at the bottom: they lie
  /// on our page, so they need the colour that can be read there
  static SystemUiOverlayStyle _systemBars(BuildContext context) {
    final theme = Theme.brightnessOf(context);
    final icons = theme == .dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: theme, // the same for iOS
      // Only used before Android 15, where the page ends above the buttons
      systemNavigationBarColor: context.colors.background,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarContrastEnforced: false,
    );
  }
}

/// Lays the colour of the page behind the phone's clock and symbols while the
/// page scrolls below them
class const _ReadableStatusBar({required final Widget child})
    extends StatefulWidget {
  @override
  State<_ReadableStatusBar> createState() => _ReadableStatusBarState();
}

class _ReadableStatusBarState extends State<_ReadableStatusBar> {
  /// From 0 at the top of the page to 1 when its content reaches the clock
  double _strength = 0;

  bool _follow(Notification notification) {
    // The depth leaves out what scrolls inside of the page. The second kind
    // comes when a page opens in its middle or changes its length.
    final page = switch (notification) {
      ScrollUpdateNotification(depth: 0, :final metrics) => metrics,
      ScrollMetricsNotification(depth: 0, :final metrics) => metrics,
      _ => null,
    };
    if (page != null) {
      final strength = clampDouble(page.pixels / AppPage._edge, 0, 1);
      if (strength != _strength) setState(() => _strength = strength);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final color = context.colors.background;
    return NotificationListener(
      onNotification: _follow,
      child: Stack(
        children: [
          widget.child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            // It fades out below the clock, so that nothing is cut off
            height: MediaQuery.paddingOf(context).top * 1.4,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: .topCenter,
                    end: .bottomCenter,
                    colors: [
                      for (final opacity in [0.92, 0.8, 0.0])
                        color.withValues(alpha: opacity * _strength),
                    ],
                    stops: const [0, 0.6, 1],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
