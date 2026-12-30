import 'package:fitadel/add_food/add_food_page.dart';
import 'package:fitadel/diary/diary_page.dart';
import 'package:fitadel/goals/goals_page.dart';
import 'package:fitadel/main_pages.dart';
import 'package:fitadel/settings/settings_page.dart';
import 'package:fitadel/sign_in/sign_in.dart';
import 'package:fitadel/sign_in/sign_in_view_model.dart';
import 'package:fitadel/sign_in/welcome_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Every page of the app and its address. Whoever isn't signed in gets to the
/// welcome page from all of them.
final Provider<GoRouter> routerProvider = Provider((ref) {
  final isSignedIn = ValueNotifier(false);
  ref.listen(
    signInProvider.select((state) => state is SignedIn),
    (_, now) => isSignedIn.value = now,
    fireImmediately: true,
  );
  final router = GoRouter(
    initialLocation: '/diary',
    refreshListenable: isSignedIn,
    redirect: (_, place) => switch (place.matchedLocation) {
      '/welcome' => isSignedIn.value ? '/diary' : null,
      _ => isSignedIn.value ? null : '/welcome',
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomePage()),
      // The main pages stay alive side by side, so each is as it was left
      StatefulShellRoute.indexedStack(
        builder: (context, _, pages) => MainPages(
          selected: pages.currentIndex,
          onSelected: pages.goBranch,
          onAddFood: () => context.push('/add-food'),
          child: pages,
        ),
        branches: [
          for (final (path, page) in const [
            ('/diary', DiaryPage()),
            ('/goals', GoalsPage()),
            ('/settings', SettingsPage()),
          ])
            StatefulShellBranch(
              routes: [GoRoute(path: path, builder: (_, _) => page)],
            ),
        ],
      ),
      GoRoute(path: '/add-food', builder: (_, _) => const AddFoodPage()),
    ],
  );
  ref
    ..onDispose(router.dispose)
    ..onDispose(isSignedIn.dispose);
  return router;
});
