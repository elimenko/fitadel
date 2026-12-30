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
}
