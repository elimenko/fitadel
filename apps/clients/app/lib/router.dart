import 'package:fitadel/add_food/add_food_page.dart';
import 'package:fitadel/diary/diary_page.dart';
import 'package:fitadel/goals/goals_page.dart';
import 'package:fitadel/main_pages.dart';
import 'package:fitadel/settings/settings_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Every page of the app and its address
final Provider<GoRouter> routerProvider = Provider((ref) {
  final router = GoRouter(
    initialLocation: '/diary',
    routes: [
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
  ref.onDispose(router.dispose);
  return router;
});
