import 'package:fitadel/add_food/add_food_page.dart';
import 'package:fitadel/diary/diary_page.dart';
import 'package:fitadel/goals/goals_page.dart';
import 'package:fitadel_widgetbook/pages/page_of_app.dart';
import 'package:widgetbook/widgetbook.dart';

final mainPageUseCases = WidgetbookComponent(
  name: 'Main pages',
  useCases: [
    WidgetbookUseCase(
      name: 'Opening the app',
      builder: (_) => pageOfApp(const DiaryPage(), inBar: 0),
    ),
    WidgetbookUseCase(
      name: 'Going to another main page',
      builder: (_) => pageOfApp(const GoalsPage(), inBar: 1),
    ),
    WidgetbookUseCase(
      name: 'Opening and closing Add food',
      builder: (_) => pageOfApp(const AddFoodPage()),
    ),
  ],
);
