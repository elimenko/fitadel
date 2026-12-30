import 'package:fitadel/l10n/words.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/components/buttons.dart';
import 'package:fitadel_widgetbook/components/cards.dart';
import 'package:fitadel_widgetbook/components/choices.dart';
import 'package:fitadel_widgetbook/components/diary.dart';
import 'package:fitadel_widgetbook/components/energy.dart';
import 'package:fitadel_widgetbook/components/fields.dart';
import 'package:fitadel_widgetbook/components/navigation.dart';
import 'package:fitadel_widgetbook/components/page.dart';
import 'package:fitadel_widgetbook/examples/add_food.dart';
import 'package:fitadel_widgetbook/examples/diary.dart';
import 'package:fitadel_widgetbook/examples/goals.dart';
import 'package:fitadel_widgetbook/foundations/background.dart';
import 'package:fitadel_widgetbook/foundations/colors.dart';
import 'package:fitadel_widgetbook/foundations/icons.dart';
import 'package:fitadel_widgetbook/foundations/logo.dart';
import 'package:fitadel_widgetbook/foundations/text_styles.dart';
import 'package:fitadel_widgetbook/pages/main_pages.dart';
import 'package:fitadel_widgetbook/pages/settings.dart';
import 'package:fitadel_widgetbook/pages/welcome.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

/// Everything in the playground. The tests go through the same list: each use
/// case here has an approved picture in every theme, and works with large
/// letters and on narrow phones.
final List<WidgetbookNode> useCases = [
  WidgetbookFolder(
    name: 'Foundations',
    children: [
      backgroundUseCases,
      colorUseCases,
      textStyleUseCases,
      iconUseCases,
      logoUseCases,
    ],
  ),
  WidgetbookFolder(
    name: 'Components',
    children: [
      buttonUseCases,
      choiceUseCases,
      fieldUseCases,
      cardUseCases,
      arcUseCases,
      figureUseCases,
      nutrientUseCases,
      weekUseCases,
      mealUseCases,
      pageUseCases,
      headerUseCases,
      barUseCases,
    ],
  ),
  // The pages of the app itself, with invented data
  WidgetbookFolder(
    name: 'Pages',
    children: [welcomeUseCases, mainPageUseCases, settingsUseCases],
  ),
  // Pages made of the components alone. Each one leaves when the app has it.
  WidgetbookFolder(
    name: 'Examples',
    children: [diaryUseCases, addFoodUseCases, goalsUseCases],
  ),
];

final Map<String, ThemeData> themes = {
  'dark': buildAppTheme(.dark, .sky),
  'dark-plain': buildAppTheme(.dark, .plain),
  'light': buildAppTheme(.light, .sky),
  'light-plain': buildAppTheme(.light, .plain),
};

/// The app around a use case, with everything but its theme
Widget inApp(Widget useCase) => MaterialApp(
  debugShowCheckedModeBanner: false,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: useCase,
);

Widget inTheme(ThemeData theme, Widget useCase) => Theme(
  data: theme,
  child: Material(child: useCase),
);

class const Playground({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Widgetbook(
    directories: useCases,
    appBuilder: (_, useCase) => inApp(useCase),
    addons: [
      ViewportAddon([Viewports.none, ...AndroidViewports.phones]),
      ThemeAddon<ThemeData>(
        themes: [
          for (final MapEntry(key: name, value: theme) in themes.entries)
            WidgetbookTheme(name: name, data: theme),
        ],
        themeBuilder: (context, theme, useCase) => inTheme(theme, useCase),
      ),
      TextScaleAddon(),
    ],
  );
}
