// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get diary => 'Diary';

  @override
  String get diaryComesLater => 'Your meals and calories will be here.';

  @override
  String get goals => 'Goals';

  @override
  String get goalsComeLater => 'Your goals will be here.';

  @override
  String get settings => 'Settings';

  @override
  String get addFood => 'Add food';

  @override
  String get addFoodComesLater => 'Searching and scanning food will be here.';

  @override
  String get close => 'Close';

  @override
  String get theme => 'Theme';

  @override
  String get auto => 'Auto';

  @override
  String get autoHint => 'Auto follows your phone.';

  @override
  String get dark => 'Dark';

  @override
  String get light => 'Light';

  @override
  String get background => 'Background';

  @override
  String get backgroundSky => 'Sky';

  @override
  String get backgroundPlain => 'Plain';

  @override
  String get language => 'Language';
}
