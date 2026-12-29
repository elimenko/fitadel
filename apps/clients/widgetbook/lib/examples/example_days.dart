import 'package:fitadel_design_system/fitadel_design_system.dart';

/// What the example pages show, instead of the answers of our services
class const ExampleDay({
  required final Daytime daytime,
  required final List<ExampleMeal> meals,

  /// In grams
  required final int protein,
  required final int carbs,
  required final int fat,
  required final int fibre,
}) {
  int get eaten => meals.fold(0, (sum, meal) => sum + meal.energy);
}

class const ExampleMeal(
  final AppIcons icon,
  final String name, {
  final EnergySplit? split,

  /// Name, amount, calories
  final List<(String, String, int)> foods = const [],
}) {
  int get energy => foods.fold(0, (sum, food) => sum + food.$3);
}

/// How much to eat on a day, compared with what is burned
class const ExampleGoal({
  /// So much more than burned, or less when it's negative
  required final int change,

  /// Or else in calories
  required final bool isPercent,

  /// In grams
  required final int protein,
  required final int fat,
  required final int fibre,
}) {
  int on(int burned) =>
      burned + (isPercent ? (burned * change / 100).round() : change);

  /// "−20%" or "+100"
  String get label =>
      '${change < 0 ? '−' : '+'}${change.abs()}${isPercent ? '%' : ''}';
}

const losingWeight = ExampleGoal(
  change: -20,
  isPercent: true,
  protein: 140,
  fat: 65,
  fibre: 30,
);

const gainingWeight = ExampleGoal(
  change: 100,
  isPercent: false,
  protein: 180,
  fat: 90,
  fibre: 35,
);

const _breakfast = ExampleMeal(
  .breakfast,
  'Breakfast',
  split: EnergySplit(protein: 64, carbs: 280, fat: 72),
  foods: [
    ('Oatmeal', '60 g', 222),
    ('Milk 2%', '200 ml', 100),
    ('Banana', '120 g', 107),
  ],
);

const _lunch = ExampleMeal(
  .lunch,
  'Lunch',
  split: EnergySplit(protein: 208, carbs: 224, fat: 144),
  foods: [
    ('Chicken breast, grilled', '150 g', 248),
    ('Rice, cooked', '200 g', 260),
    ('Olive oil', '10 g', 88),
  ],
);

const usualDay = ExampleDay(
  daytime: .midday,
  protein: 68,
  carbs: 125,
  fat: 25,
  fibre: 10,
  meals: [
    _breakfast,
    _lunch,
    ExampleMeal(.dinner, 'Dinner'),
    ExampleMeal(.snack, 'Snack'),
  ],
);

const overTheGoal = ExampleDay(
  daytime: .evening,
  protein: 130,
  carbs: 190,
  fat: 71,
  fibre: 21,
  meals: [
    _breakfast,
    _lunch,
    ExampleMeal(
      .dinner,
      'Dinner',
      split: EnergySplit(protein: 148, carbs: 146, fat: 166),
      foods: [
        ('Salmon, baked', '150 g', 309),
        ('Potatoes, boiled', '200 g', 174),
      ],
    ),
    ExampleMeal(
      .snack,
      'Snack',
      split: EnergySplit(protein: 101, carbs: 115, fat: 243),
      foods: [
        ('Skyr, natural', '150 g', 96),
        ('Almonds', '20 g', 116),
        ('Dark chocolate', '40 g', 239),
      ],
    ),
  ],
);

const dayOfGainingWeight = ExampleDay(
  daytime: .evening,
  protein: 183,
  carbs: 398,
  fat: 79,
  fibre: 34,
  meals: [
    ExampleMeal(
      .breakfast,
      'Breakfast',
      split: EnergySplit(protein: 105, carbs: 516, fat: 123),
      foods: [
        ('Oatmeal', '100 g', 370),
        ('Milk 2%', '300 ml', 150),
        ('Banana', '240 g', 214),
      ],
    ),
    ExampleMeal(
      .lunch,
      'Lunch',
      split: EnergySplit(protein: 291, carbs: 451, fat: 166),
      foods: [
        ('Chicken breast, grilled', '200 g', 330),
        ('Rice, cooked', '400 g', 520),
        ('Olive oil', '10 g', 88),
      ],
    ),
    ExampleMeal(
      .dinner,
      'Dinner',
      split: EnergySplit(protein: 162, carbs: 322, fat: 171),
      foods: [
        ('Salmon, baked', '150 g', 309),
        ('Potatoes, boiled', '400 g', 348),
      ],
    ),
    ExampleMeal(
      .snack,
      'Snack',
      split: EnergySplit(protein: 172, carbs: 302, fat: 248),
      foods: [
        ('Skyr, natural', '300 g', 192),
        ('Dark chocolate', '40 g', 239),
        ('Granola', '70 g', 301),
      ],
    ),
  ],
);

const firstDay = ExampleDay(
  daytime: .morning,
  protein: 0,
  carbs: 0,
  fat: 0,
  fibre: 0,
  meals: [
    ExampleMeal(.breakfast, 'Breakfast'),
    ExampleMeal(.lunch, 'Lunch'),
    ExampleMeal(.dinner, 'Dinner'),
    ExampleMeal(.snack, 'Snack'),
  ],
);

const usualDayInRussian = ExampleDay(
  daytime: .midday,
  protein: 68,
  carbs: 125,
  fat: 25,
  fibre: 10,
  meals: [
    ExampleMeal(
      .breakfast,
      'Завтрак',
      split: EnergySplit(protein: 64, carbs: 280, fat: 72),
      foods: [
        ('Сырники из творога со сметаной и вишнёвым вареньем', '150 г', 322),
        ('Банан', '120 г', 107),
      ],
    ),
    ExampleMeal(
      .lunch,
      'Обед',
      split: EnergySplit(protein: 208, carbs: 224, fat: 144),
      foods: [
        ('Куриная грудка на гриле', '150 г', 248),
        ('Рис отварной', '200 г', 260),
        ('Оливковое масло', '10 г', 88),
      ],
    ),
    ExampleMeal(.dinner, 'Ужин'),
    ExampleMeal(.snack, 'Перекус'),
  ],
);

/// The words of the example pages. The app will have files with translations.
enum ExampleWords({
  required final List<String> week,
  required final String thousands,
  required final String today,
  required final String date,
  required final String openCalendar,
  required final String diary,
  required final String goals,
  required final String settings,
  required final String addFood,
  required final String addTo,
  required final String kcal,
  required final String grams,
  required final String deficit,
  required final String surplus,
  required final String goal,
  required final String eaten,
  required final String left,
  required final String over,
  required final String burned,
  required final String usualBurn,
  required final String burnedToday,
  required final String add,
  required final String addBurned,
  required final String whyBurned,
  required final String changeBurned,
  required final String wholeDay,
  required final String onlyToday,
  required final String everyDay,
  required final String cancel,
  required final String save,
  required final String protein,
  required final String carbs,
  required final String fat,
  required final String fibre,
}) {
  english(
    week: ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    thousands: ',',
    today: 'Today',
    date: 'Sunday, 27 December',
    openCalendar: 'Open calendar',
    diary: 'Diary',
    goals: 'Goals',
    settings: 'Settings',
    addFood: 'Add food',
    addTo: 'Add to',
    kcal: 'kcal',
    grams: 'g',
    deficit: 'kcal deficit',
    surplus: 'kcal surplus',
    goal: 'Goal',
    eaten: 'Eaten',
    left: 'Left to eat',
    over: 'Over by',
    burned: 'Burned',
    usualBurn: 'Usual burn',
    burnedToday: 'Burned today',
    add: 'Add',
    addBurned: 'Add burned calories',
    whyBurned: 'to see your deficit and goal',
    changeBurned: 'Change burned calories',
    wholeDay: 'whole day, including at rest',
    onlyToday: 'Today',
    everyDay: 'Every day',
    cancel: 'Cancel',
    save: 'Save',
    protein: 'Protein',
    carbs: 'Carbs',
    fat: 'Fat',
    fibre: 'Fibre',
  ),
  russian(
    week: ['П', 'В', 'С', 'Ч', 'П', 'С', 'В'],
    thousands: ' ',
    today: 'Сегодня',
    date: 'Воскресенье, 27 декабря',
    openCalendar: 'Открыть календарь',
    diary: 'Дневник',
    goals: 'Цели',
    settings: 'Настройки',
    addFood: 'Добавить еду',
    addTo: 'Добавить:',
    kcal: 'ккал',
    grams: 'г',
    deficit: 'ккал дефицита',
    surplus: 'ккал профицита',
    goal: 'Цель',
    eaten: 'Съедено',
    left: 'Осталось',
    over: 'Сверх цели',
    burned: 'Сожжено',
    usualBurn: 'Обычный день',
    burnedToday: 'Сожжено сегодня',
    add: 'Внести',
    addBurned: 'Внести сожжённые калории',
    whyBurned: 'чтобы увидеть дефицит и цель',
    changeBurned: 'Изменить сожжённые калории',
    wholeDay: 'за весь день, включая покой',
    onlyToday: 'Сегодня',
    everyDay: 'Всегда',
    cancel: 'Отмена',
    save: 'Сохранить',
    protein: 'Белки',
    carbs: 'Углеводы',
    fat: 'Жиры',
    fibre: 'Клетчатка',
  );

  /// "1,025" or "1 025"
  String pretty(int number) => number.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => thousands,
  );
}
