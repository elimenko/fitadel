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

  @override
  String get account => 'Account';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutQuestion => 'Sign out of Fitadel?';

  @override
  String get signOutHint =>
      'Your diary stays in your account. Sign in again to see it.';

  @override
  String get cancel => 'Cancel';

  @override
  String get whatItIsFor => 'What you eat and what you burn, day by day.';

  @override
  String get signIn => 'Sign in';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get newHere => 'New here? You can create an account on the next page.';

  @override
  String get signedOut => 'You’ve been signed out. Sign in again to continue.';

  @override
  String get noConnection =>
      'Can’t reach Fitadel. Check your connection and try again.';

  @override
  String get signInFailed => 'The sign-in didn’t work. Try again.';

  @override
  String get signInComesLater =>
      'Signing in from the browser comes later. For now, use the Android app.';
}
