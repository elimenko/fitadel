import 'package:fitadel_design_system/src/app_background.dart';
import 'package:fitadel_design_system/src/components/page_header.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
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

  /// Stays in place while the page scrolls
  final Widget? bottomBar,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: _systemBars(Theme.brightnessOf(context)),
    child: Scaffold(
      bottomNavigationBar: bottomBar,
      body: LayoutBuilder(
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
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                  child: Column(
                    mainAxisSize: .min,
                    crossAxisAlignment: .stretch,
                    spacing: spacing,
                    children: [
                      ?header,
                      for (final child in children)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xl,
                          ),
                          child: child,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// The clock at the top of the phone and its buttons at the bottom: they lie
  /// on our page, so they need the colour that can be read there
  static SystemUiOverlayStyle _systemBars(Brightness theme) {
    final icons = theme == .dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: theme, // the same for iOS
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarContrastEnforced: false,
    );
  }
}
