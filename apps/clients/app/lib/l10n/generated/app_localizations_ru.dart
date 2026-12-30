// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get diary => 'Дневник';

  @override
  String get diaryComesLater => 'Здесь будут ваши приёмы пищи и калории.';

  @override
  String get goals => 'Цели';

  @override
  String get goalsComeLater => 'Здесь будут ваши цели.';

  @override
  String get settings => 'Настройки';

  @override
  String get addFood => 'Добавить еду';

  @override
  String get addFoodComesLater => 'Здесь будут поиск и сканирование продуктов.';

  @override
  String get close => 'Закрыть';

  @override
  String get theme => 'Тема';

  @override
  String get auto => 'Авто';

  @override
  String get autoHint => '«Авто»: как в телефоне.';

  @override
  String get dark => 'Тёмная';

  @override
  String get light => 'Светлая';

  @override
  String get background => 'Фон';

  @override
  String get backgroundSky => 'Небо';

  @override
  String get backgroundPlain => 'Однотонный';

  @override
  String get language => 'Язык';

  @override
  String get account => 'Аккаунт';

  @override
  String get signOut => 'Выйти';

  @override
  String get signOutQuestion => 'Выйти из Fitadel?';

  @override
  String get signOutHint =>
      'Дневник останется в вашем аккаунте. Чтобы увидеть его снова, войдите.';

  @override
  String get cancel => 'Отмена';

  @override
  String get whatItIsFor => 'Сколько съедено и сожжено, день за днём.';

  @override
  String get signIn => 'Войти';

  @override
  String get signingIn => 'Входим…';

  @override
  String get newHere => 'Нет аккаунта? Создайте его на следующем шаге.';

  @override
  String get signedOut => 'Сеанс завершён. Войдите снова, чтобы продолжить.';

  @override
  String get noConnection =>
      'Нет связи с Fitadel. Проверьте интернет и попробуйте ещё раз.';

  @override
  String get signInFailed => 'Не получилось войти. Попробуйте ещё раз.';

  @override
  String get signInComesLater =>
      'Вход из браузера появится позже. Пока пользуйтесь приложением для Android.';
}
