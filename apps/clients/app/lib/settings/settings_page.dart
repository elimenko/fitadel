import 'package:fitadel/daytime.dart';
import 'package:fitadel/l10n/words.dart';
import 'package:fitadel/settings/settings.dart';
import 'package:fitadel/settings/settings_view_model.dart';
import 'package:fitadel/sign_in/account.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class const SettingsPage({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final settings = ref.watch(settingsProvider);
    final change = ref.watch(settingsProvider.notifier).change;
    return AppPage(
      daytime: ref.watch(daytimeProvider),
      dimmed: true,
      header: PageHeader(words.settings),
      children: [
        const Account(),
        _Choice(
          words.theme,
          options: {
            ThemeMode.system: words.auto,
            ThemeMode.dark: words.dark,
            ThemeMode.light: words.light,
          },
          selected: settings.theme,
          onChanged: (theme) => change(theme: theme),
        ),
        _Choice(
          words.background,
          options: {
            BackgroundStyle.sky: words.backgroundSky,
            BackgroundStyle.plain: words.backgroundPlain,
          },
          selected: settings.background,
          onChanged: (background) => change(background: background),
        ),
        _Choice(
          words.language,
          options: {
            for (final language in Language.values)
              language: language.ownName ?? words.auto,
          },
          selected: settings.language,
          onChanged: (language) => change(language: language),
        ),
        Text(
          words.autoHint,
          style: AppTextStyles.label.copyWith(color: context.colors.textSoft),
        ),
      ],
    );
  }
}

/// A part of the page: its name and the options below
class const _Choice<T extends Object>(
  final String name, {
  required final Map<T, String> options,
  required final T selected,
  required final ValueChanged<T> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: AppSpacing.sm,
    children: [
      SectionTitle(name),
      Segments(
        label: name,
        options: options,
        selected: selected,
        onChanged: onChanged,
      ),
    ],
  );
}
