/// The scenarios of openspec/specs/app/sign-in. The rules behind them are in
/// sign_in_repository_test.dart and identity_client_test.dart.
library;

import 'dart:async';

import 'package:fitadel/app.dart';
import 'package:fitadel/settings/settings_repository.dart';
import 'package:fitadel/sign_in/sign_in_repository.dart';
import 'package:fitadel/sign_in/welcome_page.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_secure_storage.dart';
import 'support/open_app.dart';

void main() {
  const signedOut = 'You’ve been signed out. Sign in again to continue.';
  const failed = 'The sign-in didn’t work. Try again.';

  /// A test that also looks for secrets in everything the app has written to
  /// the phone's log
  void scenario(String name, Future<void> Function(WidgetTester) test) =>
      testWidgets(name, (tester) async {
        final log = StringBuffer();
        await runZoned(
          () => test(tester),
          zoneSpecification: ZoneSpecification(
            print: (_, _, _, line) => log.writeln(line),
          ),
        );
        expect('$log', isNot(contains('secret')));
      });

  /// Expects the welcome page alone, with this message or without one
  void expectWelcomePage(WidgetTester tester, {String? message}) {
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(AppPage, skipOffstage: false), findsOneWidget);
    final messages = tester.widgetList<Text>(
      find.descendant(of: find.byType(Card), matching: find.byType(Text)),
    );
    expect(messages.map((text) => text.data), [?message]);
  }

  /// Expects the Diary, with no welcome page to go back to
  void expectDiary(WidgetTester tester) {
    expect(openPage(tester), 'Diary');
    expect(find.byType(WelcomePage, skipOffstage: false), findsNothing);
  }

  group('Only for people who are signed in:', () {
    scenario('The first start', (tester) async {
      await openApp(tester, signedIn: false);

      expectWelcomePage(tester);
      expect(find.widgetWithText(MainButton, 'Sign in'), findsOneWidget);
      expect(
        find.text('New here? You can create an account on the next page.'),
        findsOneWidget,
      );
    });

    scenario('the logo is where its colours can be seen', (tester) async {
      // In a browser, and on phones with a low and a high status bar. The
      // design system checks these colours from 160 to 320 px down.
      for (final statusBar in [0.0, 24.0, 52.0]) {
        tester.view.padding = FakeViewPadding(top: statusBar);
        await openApp(tester, signedIn: false);

        final logo = tester.getRect(find.byType(AppLogo));
        expect(logo.top, greaterThanOrEqualTo(160), reason: '$statusBar');
        expect(logo.bottom, lessThanOrEqualTo(320), reason: '$statusBar');
      }
    });

    scenario('The web version', (tester) async {
      await openApp(tester, signedIn: false);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            settingsRepositoryProvider.overrideWithValue(
              await SettingsRepository.open(),
            ),
            // What main() gives there
            signInRepositoryProvider.overrideWithValue(null),
          ],
          child: const FitadelApp(),
        ),
      );
      await tester.pumpAndSettle();

      expectWelcomePage(tester);
      expect(find.byType(MainButton), findsNothing);
      expect(
        find.text(
          'Signing in from the browser comes later. '
          'For now, use the Android app.',
        ),
        findsOneWidget,
      );
    });
  });

  group('Signing in:', () {
    scenario('Signing in with a password', (tester) async {
      await openApp(tester, signedIn: false);
      late Uri page;
      browser.person = (it) => identity.signIn(page = it);

      await signIn(tester);

      expect('$page', startsWith('http://localhost:8080/oidc/auth?'));
      expectDiary(tester);
    });

    scenario('Creating an account', (tester) async {
      await openApp(tester, signedIn: false);
      late Uri page;
      final account = Completer<Uri?>();
      browser.person = (it) {
        page = it;
        return account.future;
      };
      await signIn(tester);

      // They look for the email with the link, which takes a while
      leaveApp(tester);
      await tester.pump(const Duration(hours: 1));
      account.complete(identity.signIn(page));
      await returnToApp(tester);

      expectDiary(tester);
    });

    scenario('While they sign in', (tester) async {
      await openApp(tester, signedIn: false);
      browser.person = (_) => Completer<Uri?>().future;

      // The second time is faster than the page can change
      await tester.tap(find.text('Sign in'));
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(browser.authTabs, hasLength(1));
      final button = find.widgetWithText(MainButton, 'Signing in…');
      expect(tester.widget<MainButton>(button).onPressed, isNull);
    });

    scenario('the app is opened again meanwhile', (tester) async {
      await openApp(tester, signedIn: false);
      final storing = Completer<void>();
      storage.delay = storing.future;
      await signIn(tester);
      expect(identity.refreshToken, isNotNull);

      leaveApp(tester);
      await returnToApp(tester);
      storing.complete();
      await tester.pumpAndSettle();

      expectDiary(tester);
    });

    scenario('asks for pages in the language of the app', (tester) async {
      await openApp(
        tester,
        signedIn: false,
        languages: const [Locale('ru', 'RU')],
      );
      late Uri page;
      browser.person = (it) => identity.signIn(page = it);

      await signIn(tester);

      expect(page.queryParameters['ui_locales'], 'ru');
    });
  });

  for (final (how, person) in <(String, Uri? Function(Uri))>[
    ('with "Cancel" on the page', (page) => identity.cancel(page)),
    ('by closing the browser', (_) => null),
  ]) {
    scenario('Cancelling $how', (tester) async {
      await openApp(tester, signedIn: false);
      browser.person = person;

      await signIn(tester);

      expectWelcomePage(tester);

      browser.person = identity.signIn;
      await signIn(tester);

      expectDiary(tester);
    });
  }

  group("A sign-in that doesn't work:", () {
    scenario('No connection', (tester) async {
      await openApp(tester, signedIn: false);
      identity.isReachable = false;

      await signIn(tester);

      expectWelcomePage(
        tester,
        message: 'Can’t reach Fitadel. Check your connection and try again.',
      );
      expect(browser.authTabs, isEmpty);

      identity.isReachable = true;
      await signIn(tester);

      expectDiary(tester);
    });

    scenario('An answer to a sign-in nobody started', (tester) async {
      await openApp(tester, signedIn: false);
      browser.person = (page) {
        final answer = identity.signIn(page);
        return answer.replace(
          queryParameters: {...answer.queryParameters, 'state': 'another'},
        );
      };

      await signIn(tester);

      expectWelcomePage(tester, message: failed);
      expect(storage.signIn, isNull);
    });

    scenario('people can try again after any error', (tester) async {
      await openApp(tester, signedIn: false);
      browser.person = (_) => throw StateError('secret');

      await signIn(tester);

      expect(tester.takeException(), StateError);
      expectWelcomePage(tester, message: failed);

      browser.person = identity.signIn;
      await signIn(tester);

      expectDiary(tester);
    });

    scenario('screen readers say the message', (tester) async {
      await openApp(tester, signedIn: false);
      identity.isReachable = false;

      await signIn(tester);

      final message = find.textContaining('Can’t reach Fitadel');
      expect(tester.getSemantics(message), isSemantics(isLiveRegion: true));
    });
  });

  group('Staying signed in:', () {
    scenario('Coming back the next day', (tester) async {
      await openApp(tester, signedIn: false);
      await signIn(tester);
      await tester.pump(const Duration(days: 1));

      await startAgain(tester);

      // From the first picture on
      expectDiary(tester);
      await tester.pumpAndSettle();
      expectDiary(tester);
    });

    scenario('Opening the app without a connection', (tester) async {
      await openApp(tester);
      identity.isReachable = false;

      await startAgain(tester);
      await tester.pumpAndSettle();

      expectDiary(tester);
    });

    scenario('After a long break', (tester) async {
      await openApp(tester);
      // As identity does after 90 days
      identity.end();

      await startAgain(tester);
      await tester.pumpAndSettle();

      expectWelcomePage(tester, message: signedOut);

      await signIn(tester);

      expectDiary(tester);
    });
  });

  // This time the app was only in the background, on a page on top of another
  scenario('A new password', (tester) async {
    await openApp(tester);
    await tester.tap(find.bySemanticsLabel('Add food'));
    await tester.pumpAndSettle();
    leaveApp(tester);
    identity.end();

    // It has an access token that is still good for some minutes
    await returnToApp(tester);

    expectWelcomePage(tester, message: signedOut);
  });

  scenario('Looking at the account', (tester) async {
    await openApp(tester, signedIn: false);
    await signIn(tester);

    await goTo(tester, 'Settings');
    expect(find.text('anna@example.com'), findsOneWidget);

    // Also from what the phone has stored
    identity.isReachable = false;
    await startAgain(tester);
    await tester.pumpAndSettle();
    await goTo(tester, 'Settings');
    expect(find.text('anna@example.com'), findsOneWidget);
  });

  group('Signing out:', () {
    Future<void> openQuestion(WidgetTester tester) async {
      await goTo(tester, 'Settings');
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    }

    Future<void> answer(WidgetTester tester, String answer) async {
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(answer),
        ),
      );
      await tester.pumpAndSettle();
    }

    scenario('Signing out in Settings', (tester) async {
      await openApp(tester);

      await openQuestion(tester);
      await answer(tester, 'Sign out');

      expectWelcomePage(tester);
      expect(storage.signIn, isNull);
      // Nobody can use a copy of it either
      expect(identity.refreshToken, isNull);
    });

    for (final (how, change) in <(String, Future<void> Function(WidgetTester))>[
      ('with "Cancel"', (tester) => answer(tester, 'Cancel')),
      ('by going back', goBack),
      (
        'by tapping beside the question',
        (tester) async {
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
        },
      ),
    ]) {
      scenario('Changing their mind $how', (tester) async {
        await openApp(tester);

        await openQuestion(tester);
        await change(tester);

        expect(find.byType(AlertDialog), findsNothing);
        expect(openPage(tester), 'Settings');
        expect(storage.signIn, isNotNull);
        expect(identity.refreshToken, isNotNull);
      });
    }

    scenario('Signing out without a connection', (tester) async {
      await openApp(tester);
      final noticed = Completer<void>();
      identity
        ..isReachable = false
        ..delay = noticed.future;

      await openQuestion(tester);
      await answer(tester, 'Sign out');

      expectWelcomePage(tester);
      expect(storage.signIn, isNull);

      // They asked for it, so there is nothing to tell them
      noticed.complete();
      await tester.pumpAndSettle();
      expectWelcomePage(tester);
    });

    scenario('the next person sees their own account', (tester) async {
      await openApp(tester);
      await openQuestion(tester);
      await answer(tester, 'Sign out');

      identity.claims = const {'email': 'boris@example.com'};
      await signIn(tester);

      expectDiary(tester);
      await goTo(tester, 'Settings');
      expect(find.text('boris@example.com'), findsOneWidget);
      expect(find.text('anna@example.com', skipOffstage: false), findsNothing);
    });

    scenario('the question leaves with the page', (tester) async {
      await openApp(tester);
      await openQuestion(tester);
      leaveApp(tester);
      identity.end();

      await returnToApp(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expectWelcomePage(tester, message: signedOut);
    });

    scenario('screen readers say the question', (tester) async {
      await openApp(tester);

      await openQuestion(tester);

      expect(
        find.semantics.byPredicate(
          (node) =>
              node.label == 'Sign out of Fitadel?' &&
              node.flagsCollection.namesRoute,
        ),
        findsOne,
      );
    });

    scenario('the welcome page keeps the chosen look', (tester) async {
      await openApp(tester);
      await goTo(tester, 'Settings');
      await tester.tap(find.text('Dark'));
      await tester.tap(find.text('Русский'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выйти'));
      await tester.pumpAndSettle();
      await answer(tester, 'Выйти');

      expectWelcomePage(tester);
      expect(find.text('Войти'), findsOneWidget);
      final page = tester.element(find.byType(AppPage));
      expect(Theme.brightnessOf(page), Brightness.dark);
    });
  });

  scenario('A new phone', (tester) async {
    await openApp(tester);
    // If Android copied the data after all, the key would still be missing
    storage = FakeSecureStorage.install(stored: FakeSecureStorage.signedIn)
      ..broken = {'read'};

    await startAgain(tester);
    await tester.pumpAndSettle();

    expect(tester.takeException(), PlatformException);
    expectWelcomePage(tester);
    expect(storage.signIn, isNull);
  });
}
