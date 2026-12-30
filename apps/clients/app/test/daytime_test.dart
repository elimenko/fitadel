/// "The sky follows the day" of openspec/specs/app/appearance
library;

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:fitadel/daytime.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/open_app.dart';

void main() {
  Daytime sky(WidgetTester tester) =>
      tester.widget<AppPage>(find.byType(AppPage)).daytime;

  /// Runs a test that begins at this time. The clock goes on with each `pump`.
  Future<void> from(
    WidgetTester tester,
    DateTime begin,
    Future<void> Function() test,
  ) {
    DateTime passed() => tester.binding.clock.now();
    final before = passed();
    return withClock(Clock(() => begin.add(passed().difference(before))), test);
  }

  // Without this the sky is still right, but the phone never rests, and the
  // tests below never end
  test('nothing happens before the next part of the day begins', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    fakeAsync(initialTime: DateTime(2026, 1, 15, 22), (time) {
      final container = ProviderContainer()..read(daytimeProvider);
      expect(time.pendingTimers.single.duration, const Duration(hours: 7));
      container.dispose();
    });
  });

  testWidgets('each part of the day begins at its hour', (tester) async {
    await from(tester, DateTime(2026, 1, 15, 4, 59), () async {
      await openApp(tester);
      expect(sky(tester), Daytime.night);

      const minute = Duration(minutes: 1);
      for (final (daytime, hours) in [
        (Daytime.morning, 6),
        (Daytime.midday, 6),
        (Daytime.evening, 5),
        (Daytime.night, 7),
        (Daytime.morning, 6),
      ]) {
        await tester.pump(minute);
        expect(sky(tester), daytime, reason: 'at the hour');
        await tester.pump(Duration(hours: hours) - minute);
        expect(sky(tester), daytime, reason: 'a minute before the next one');
      }
    });
  });

  testWidgets('A new part of the day begins', (tester) async {
    await from(tester, DateTime(2026, 1, 15, 16, 59), () async {
      await openApp(tester);
      await onEveryPage(tester, () => expect(sky(tester), Daytime.midday));

      await tester.pump(const Duration(minutes: 1));

      expect(sky(tester), Daytime.evening);
      await onEveryPage(tester, () => expect(sky(tester), Daytime.evening));
    });
  });

  testWidgets('A new part of the day begins on the welcome page', (
    tester,
  ) async {
    await from(tester, DateTime(2026, 1, 15, 16, 59), () async {
      await openApp(tester, signedIn: false);
      expect(sky(tester), Daytime.midday);

      await tester.pump(const Duration(minutes: 1));

      expect(sky(tester), Daytime.evening);
    });
  });

  testWidgets('Coming back later', (tester) async {
    var time = DateTime(2026, 1, 15, 9);
    await withClock(Clock(() => time), () async {
      await openApp(tester);
      expect(sky(tester), Daytime.morning);

      leaveApp(tester);
      // No timer runs while the phone sleeps, so only the clock moves here
      time = DateTime(2026, 1, 15, 23);
      await returnToApp(tester);

      expect(sky(tester), Daytime.night);
    });
  });
}
