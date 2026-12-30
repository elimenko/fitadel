import 'package:fitadel/sign_in/sign_in_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_secure_storage.dart';

void main() {
  const signIn = (refreshToken: 'secret-token', email: 'anna@example.com');
  const storage = SignInStorage();

  /// What the app has written to the phone's log
  late List<String> reports;

  setUp(() {
    reports = [];
    final before = FlutterError.onError;
    FlutterError.onError = (details) => reports.add('$details');
    addTearDown(() => FlutterError.onError = before);
  });

  test('keeps a sign-in until it is deleted', () async {
    FakeSecureStorage.install();
    expect(await storage.read(), isNull);

    await storage.write(signIn);
    expect(await storage.read(), signIn);

    await storage.delete();
    expect(await storage.read(), isNull);
    expect(reports, isEmpty);
  });

  for (final (what, stored) in [
    // The answer of the package when it couldn't decrypt its data
    ('an excuse of the package', 'Data has been reset'),
    ('half a sign-in', '{"refreshToken": "secret-tok'),
    ('a sign-in without an address', '{"refreshToken": "secret-token"}'),
    (
      'a sign-in of another shape',
      '{"refreshToken": ["secret-token"], "email": "anna@example.com"}',
    ),
  ]) {
    test('takes $what as signed out and deletes it', () async {
      final phone = FakeSecureStorage.install(stored: stored);

      expect(await storage.read(), isNull);

      expect(phone.signIn, isNull);
      expect(reports.single, contains('while reading the sign-in'));
      expect(reports.single, isNot(contains('secret')));
    });
  }

  test("goes on when the phone's storage is broken", () async {
    final phone = FakeSecureStorage.install(stored: 'secret')
      ..broken = {'read', 'write'};

    expect(await storage.read(), isNull);
    expect(phone.signIn, isNull);

    await storage.write(signIn);
    phone.broken = {'delete'};
    await storage.delete();

    expect(reports, [
      contains('while reading the sign-in'),
      contains('while keeping the sign-in'),
      contains('while deleting the sign-in'),
    ]);
    expect(reports.join(), isNot(contains('secret')));
  });
}
