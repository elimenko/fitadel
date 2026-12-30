/// The scenarios of openspec/specs/app/language
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/open_app.dart';

void main() {
  const russian = Locale('ru', 'RU');
  const polish = Locale('pl', 'PL');

  /// Everything the open page says, to eyes and to screen readers
  Set<String> words(WidgetTester tester) {
    final nodes = find.semantics.byPredicate((_) => true).evaluate();
    return {
      for (final text in tester.widgetList<RichText>(find.byType(RichText)))
        text.text.toPlainText(),
      for (final node in nodes) ...[
        node.label,
        node.value,
        node.hint,
        node.tooltip,
      ],
    };
  }

  /// No word on the open page may have a letter of the other [alphabet], apart
  /// from names.
  void readPage(
    WidgetTester tester, {
    required String alphabet,
    required Pattern except,
  }) {
    for (final said in words(tester)) {
      expect(said.replaceAll(except, ''), isNot(matches('[$alphabet]')));
    }
  }

  /// Goes through the whole app and returns the titles of its pages
  Future<List<String>> readEveryPage(
    WidgetTester tester, {
    required String alphabet,
    required Pattern except,
  }) async {
    final titles = <String>[];
    await onEveryPage(tester, () {
      titles.add(openPage(tester));
      readPage(tester, alphabet: alphabet, except: except);
    });
    return titles;
  }

  testWidgets('The app in Russian', (tester) async {
    await openApp(tester, languages: [russian], signedIn: false);
    readPage(tester, alphabet: 'A-Za-z', except: 'Fitadel');
    await signIn(tester);

    final names = RegExp('Fitadel|English|anna@example.com');
    expect(await readEveryPage(tester, alphabet: 'A-Za-z', except: names), [
      'Дневник',
      'Цели',
      'Настройки',
      'Добавить еду',
    ]);

    await goTo(tester, 'Настройки');
    await tester.tap(find.text('Выйти'));
    await tester.pumpAndSettle();
    expect(find.text('Выйти из Fitadel?'), findsOneWidget);
    readPage(tester, alphabet: 'A-Za-z', except: names);
  });

  testWidgets('A phone in Russian', (tester) async {
    await openApp(tester, languages: [russian]);

    expect(openPage(tester), 'Дневник');
  });

  for (final (languages, title) in [
    ([polish, russian], 'Дневник'),
    // A later language isn't better for having no country
    ([polish, russian, const Locale('en')], 'Дневник'),
    ([polish, const Locale('en', 'US'), const Locale('ru')], 'Diary'),
  ]) {
    final names = languages.join(', ');
    testWidgets('A phone with several languages: $names', (tester) async {
      await openApp(tester, languages: languages);

      expect(openPage(tester), title);
    });
  }

  testWidgets('A phone in another language', (tester) async {
    await openApp(tester, languages: [polish]);

    expect(openPage(tester), 'Diary');
  });

  testWidgets('Choosing a language', (tester) async {
    await openApp(tester, languages: [russian]);
    await goTo(tester, 'Настройки');

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(
      await readEveryPage(tester, alphabet: 'А-Яа-яЁё', except: 'Русский'),
      ['Diary', 'Goals', 'Settings', 'Add food'],
    );
  });

  testWidgets("Finding one's own language", (tester) async {
    await openApp(tester);
    await goTo(tester, 'Settings');
    for (final next in ['Русский', 'English']) {
      expect(find.text('English'), findsOneWidget);
      expect(find.text('Русский'), findsOneWidget);
      await tester.tap(find.text(next));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('The next start in the chosen language', (tester) async {
    await openApp(tester, languages: [russian]);
    await goTo(tester, 'Настройки');
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    await startAgain(tester);

    expect(openPage(tester), 'Diary');
  });
}
