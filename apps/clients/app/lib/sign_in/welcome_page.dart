import 'dart:async';

import 'package:fitadel/daytime.dart';
import 'package:fitadel/l10n/words.dart';
import 'package:fitadel/sign_in/sign_in.dart';
import 'package:fitadel/sign_in/sign_in_view_model.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The only page for people who aren't signed in: what Fitadel is for, and the
/// button to sign in
class const WelcomePage({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = context.words;
    final state = ref.watch(signInProvider);
    return AppPage(
      daytime: ref.watch(daytimeProvider),
      // Without the veil, the logo is hard to see on some skies
      dimmed: true,
      footer: state is SignInComesLater
          ? Text(
              words.signInComesLater,
              style: AppTextStyles.body,
              textAlign: .center,
            )
          : _SignIn(
              isSigningIn: state is SigningIn,
              message: state is SignedOut
                  ? _message(words, state.problem)
                  : null,
              onPressed: () => unawaited(
                ref
                    .read(signInProvider.notifier)
                    .signIn(Localizations.localeOf(context)),
              ),
            ),
      children: [
        const SizedBox(height: AppSpacing.xxl * 5),
        const Align(child: AppLogo(width: 132)),
        Column(
          spacing: AppSpacing.sm,
          children: [
            // A name stays in one piece, also with very large letters
            FittedBox(
              fit: .scaleDown,
              // Screen readers say it when the page opens
              child: Semantics(
                header: true,
                namesRoute: true,
                child: const Text('Fitadel', style: AppTextStyles.display),
              ),
            ),
            Text(
              words.whatItIsFor,
              style: AppTextStyles.body,
              textAlign: .center,
            ),
          ],
        ),
      ],
    );
  }

  static String? _message(AppLocalizations words, SignInProblem? problem) =>
      switch (problem) {
        // They know what they did
        null || .cancelled => null,
        .noConnection => words.noConnection,
        .ended => words.signedOut,
        .failed => words.signInFailed,
      };
}

class const _SignIn({
  required final bool isSigningIn,
  required final String? message,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final words = context.words;
    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.lg,
      children: [
        if (message case final message?)
          Card(
            child: ListTile(
              leading: const AppIcon(AppIcons.problem),
              iconColor: context.colors.error,
              // It appears without a touch, so screen readers have to say it
              title: Semantics(
                liveRegion: true,
                child: Text(message, style: AppTextStyles.body),
              ),
            ),
          ),
        MainButton(
          onPressed: isSigningIn ? null : onPressed,
          child: Text(isSigningIn ? words.signingIn : words.signIn),
        ),
        Text(
          words.newHere,
          style: AppTextStyles.label.copyWith(color: context.colors.textSoft),
          textAlign: .center,
        ),
      ],
    );
  }
}
