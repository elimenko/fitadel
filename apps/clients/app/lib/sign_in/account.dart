import 'package:fitadel/l10n/words.dart';
import 'package:fitadel/sign_in/sign_in.dart';
import 'package:fitadel/sign_in/sign_in_view_model.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The part of Settings that shows whose account it is and lets them sign out
class const Account({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final email = switch (ref.watch(signInProvider)) {
      SignedIn(:final email) => email,
      // Settings are leaving the screen, and nothing should jump meanwhile
      _ => '',
    };
    final viewModel = ref.watch(signInProvider.notifier);
    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.sm,
      children: [
        SectionTitle(words.account),
        Card(
          child: Padding(
            padding: const .symmetric(horizontal: AppSpacing.xs),
            // The button goes below an address that needs the room, so that
            // people can always read all of it
            child: OverflowBar(
              alignment: .spaceBetween,
              children: [
                Padding(
                  // As much as the button has around its words
                  padding: const .all(AppSpacing.md),
                  child: Text(email, style: AppTextStyles.bodyStrong),
                ),
                TextButton(
                  onPressed: () async {
                    final isSure = await showDialog<bool>(
                      context: context,
                      builder: (_) => const SignOutQuestion(),
                    );
                    if (isSure ?? false) viewModel.signOut();
                  },
                  child: Text(words.signOut),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Closes with true for "Sign out", and with false or null for "Cancel", going
/// back or tapping beside it
class const SignOutQuestion({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return AlertDialog(
      // Android would say only that there is an alert
      semanticLabel: words.signOutQuestion,
      title: Text(words.signOutQuestion),
      content: Text(words.signOutHint),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(words.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(words.signOut),
        ),
      ],
    );
  }
}
