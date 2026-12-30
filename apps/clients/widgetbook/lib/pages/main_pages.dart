import 'package:fitadel/add_food/add_food_page.dart';
import 'package:fitadel/diary/diary_page.dart';
import 'package:fitadel/goals/goals_page.dart';
import 'package:fitadel/main_pages.dart';
import 'package:flutter/widgets.dart';
import 'package:widgetbook/widgetbook.dart';

final mainPageUseCases = WidgetbookComponent(
  name: 'Main pages',
  useCases: [
    WidgetbookUseCase(
      name: 'Opening the app',
      builder: (_) => mainPage(0, const DiaryPage()),
    ),
    WidgetbookUseCase(
      name: 'Going to another main page',
      builder: (_) => mainPage(1, const GoalsPage()),
    ),
    WidgetbookUseCase(
      name: 'Opening and closing Add food',
      builder: (_) => const AddFoodPage(),
    ),
  ],
);

/// A main page above the bar, whose buttons lead nowhere
Widget mainPage(int selected, Widget page) => MainPages(
  selected: selected,
  onSelected: (_) {},
  onAddFood: () {},
  child: page,
);
