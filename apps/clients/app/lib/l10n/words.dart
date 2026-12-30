import 'package:fitadel/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';

export 'package:fitadel/l10n/generated/app_localizations.dart';

/// Everything the app says, in its current language: `context.words.diary`
extension Words on BuildContext {
  AppLocalizations get words => AppLocalizations.of(this);
}
