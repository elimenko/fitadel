import 'package:fitadel/add_food/add_food_page.dart';
import 'package:fitadel/diary/diary_page.dart';
import 'package:fitadel/goals/goals_page.dart';
import 'package:fitadel/main_pages.dart';
import 'package:widgetbook/widgetbook.dart';

final mainPageUseCases = WidgetbookComponent(
  name: 'Main pages',
  useCases: [
    WidgetbookUseCase(
      name: 'Opening the app',
      builder: (_) => MainPages(
        selected: 0,
        onSelected: (_) {},
        onAddFood: () {},
        child: const DiaryPage(),
      ),
    ),
    WidgetbookUseCase(
      name: 'Going to another main page',
      builder: (_) => MainPages(
        selected: 1,
        onSelected: (_) {},
        onAddFood: () {},
        child: const GoalsPage(),
      ),
    ),
    WidgetbookUseCase(
      name: 'Opening and closing Add food',
      builder: (_) => const AddFoodPage(),
    ),
  ],
);
