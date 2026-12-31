/// How the app keeps a sign-in alive. What people see of it is in
/// sign_in_test.dart.
library;

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:fitadel/sign_in/browser.dart';
import 'package:fitadel/sign_in/identity_client.dart';
import 'package:fitadel/sign_in/sign_in.dart';
import 'package:fitadel/sign_in/sign_in_repository.dart';
import 'package:fitadel/sign_in/sign_in_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/fake_browser.dart';
import 'support/fake_identity.dart';
import 'support/fake_secure_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeIdentity identity;
  late FakeBrowser browser;
  late FakeSecureStorage phone;

  Future<SignInRepository> open() => SignInRepository.open(
    IdentityClient(Uri.parse('http://localhost:8080'), identity.client),
    const PhoneBrowser(),
    const SignInStorage(),
  );

  /// Opens the app of a person who signed in before
  Future<SignInRepository> openSignedIn() {
    identity.refreshToken = 'secret-old';
    phone = FakeSecureStorage.install(stored: FakeSecureStorage.signedIn);
    return open();
  }

  /// The refresh token that the phone holds
  Object? storedToken() => switch (phone.signIn) {
    null => null,
    final stored =>
      (jsonDecode(stored) as Map<String, Object?>)['refreshToken'],
  };

  /// What a request led to: a token or the problem
  Future<Object> outcome(Future<String> token) => token.then<Object>(
    (token) => token,
    onError: (Object error) => (error as SignInException).problem,
  );

  setUp(() {
    identity = FakeIdentity();
    browser = FakeBrowser.install(identity.signIn);
    phone = FakeSecureStorage.install();
  });

  test('keeps a new sign-in and gives its access token', () async {
    final repository = await open();
    expect(repository.email, isNull);

    expect(await repository.signIn(language: 'en'), 'anna@example.com');

    expect(repository.email, 'anna@example.com');
    expect(storedToken(), identity.refreshToken);
    identity.requests.clear();
    expect(await repository.accessToken(), startsWith('secret-access'));
    expect(identity.requests, isEmpty);
    expect((await open()).email, 'anna@example.com');
  });

  test('opens no browser without a connection', () async {
    final repository = await open();
    identity.isReachable = false;

    await expectLater(
      repository.signIn(language: 'en'),
      throwsA(isA<SignInException>()),
    );

    expect(browser.authTabs, isEmpty);
  });

  test('a new sign-in is there once it is stored', () async {
    final repository = await open();
    final storing = Completer<void>();
    phone.delay = storing.future;
    final signingIn = repository.signIn(language: 'en');
    await pumpEventQueue();
    identity.requests.clear();

    expect(repository.email, isNull);
    expect(await outcome(repository.accessToken()), SignInProblem.ended);
    expect(identity.requests, isEmpty);

    storing.complete();
    expect(await signingIn, 'anna@example.com');
    expect(await repository.accessToken(), startsWith('secret-access'));
  });

  test('uses an ordinary tab after one was closed', () async {
    final repository = await open();
    browser.person = (_) => null;
    for (final _ in ['an Auth Tab', 'an ordinary one']) {
      await expectLater(
        repository.signIn(language: 'en'),
        throwsA(
          isA<SignInException>().having(
            (error) => error.problem,
            'problem',
            SignInProblem.cancelled,
          ),
        ),
      );
    }
    browser.person = identity.signIn;

    await repository.signIn(language: 'en');

    expect(browser.authTabs, [true, false, false]);
    expect(repository.email, 'anna@example.com');
  });

  test('knows a stored sign-in without asking identity', () async {
    identity.isReachable = false;

    final repository = await openSignedIn();

    expect(repository.email, 'anna@example.com');
    expect(identity.requests, isEmpty);
  });

  test('renews an access token once it has ended', () async {
    final repository = await openSignedIn();
    final first = await repository.accessToken();
    Future<String> after(int minutes) => withClock(
      Clock.fixed(DateTime.now().add(Duration(minutes: minutes))),
      repository.accessToken,
    );

    expect(await after(9), first);
    expect(await after(10), isNot(first));

    expect(identity.requests, hasLength(2));
    expect(storedToken(), identity.refreshToken);
  });

  test('renews once for everyone who asks meanwhile', () async {
    final repository = await openSignedIn();
    final storing = Completer<void>();
    phone.delay = storing.future;

    final first = repository.accessToken();
    final second = repository.accessToken();
    await pumpEventQueue();
    final third = repository.accessToken();
    storing.complete();

    expect({await first, await second, await third}, hasLength(1));
    expect(identity.requests, hasLength(1));
    expect(identity.refreshToken, isNotNull);
  });

  test('renews before the access token has ended, if asked to', () async {
    final repository = await openSignedIn();
    final first = await repository.accessToken();
    final onTheWay = Completer<void>();
    identity.delay = onTheWay.future;

    final renewed = repository.renew();

    // Whoever only needs a good access token doesn't wait for it
    expect(await repository.accessToken(), first);
    onTheWay.complete();
    expect(await renewed, isNot(first));
    expect(await repository.accessToken(), await renewed);
  });

  test('an answer comes later than anyone waits for it', () {
    fakeAsync((time) {
      late SignInRepository repository;
      unawaited(openSignedIn().then((it) => repository = it));
      time.flushMicrotasks();
      final onTheWay = Completer<void>();
      identity.delay = onTheWay.future;
      Object? first;
      unawaited(outcome(repository.accessToken()).then((it) => first = it));
      time.elapse(const Duration(seconds: 29));
      expect(first, isNull);
      time.elapse(const Duration(seconds: 1));
      expect(first, SignInProblem.noConnection);

      Object? next;
      unawaited(outcome(repository.accessToken()).then((it) => next = it));
      time.elapse(const Duration(seconds: 20));
      onTheWay.complete();
      time.flushMicrotasks();

      expect(next, startsWith('secret-access'));
      expect(identity.requests, hasLength(1));
      expect(storedToken(), identity.refreshToken);
    });
  });

  test('stores a refresh token before anyone gets the access token', () async {
    final repository = await openSignedIn();
    final storing = Completer<void>();
    phone.delay = storing.future;
    Object? given;

    unawaited(outcome(repository.accessToken()).then((it) => given = it));
    await pumpEventQueue();
    expect(identity.refreshToken, isNot('secret-old'));
    expect(given, isNull);

    storing.complete();
    await pumpEventQueue();
    expect(given, startsWith('secret-access'));
    expect(storedToken(), identity.refreshToken);
  });

  test('a refused refresh token ends the sign-in', () async {
    final repository = await openSignedIn();
    var ended = 0;
    repository.ended.listen((_) => ended++);
    identity.end();

    expect(await outcome(repository.accessToken()), SignInProblem.ended);
    await pumpEventQueue();

    expect(ended, 1);
    expect(repository.email, isNull);
    expect(phone.signIn, isNull);
  });

  for (final (what, break_) in <(String, void Function(FakeIdentity))>[
    ('no connection', (it) => it.isReachable = false),
    ('an error of the server', (it) => it.answer = http.Response('', 500)),
    (
      "the page of a hotel's Wi-Fi",
      (it) => it.answer = http.Response('<h1>Hello</h1>', 200),
    ),
    (
      'another refusal',
      (it) => it.answer = FakeIdentity.json({
        'error': 'invalid_client',
      }, status: 401),
    ),
  ]) {
    test('$what does not end it', () async {
      final repository = await openSignedIn();
      repository.ended.listen((_) => fail('it has not ended'));
      break_(identity);

      expect(await outcome(repository.accessToken()), isA<SignInProblem>());

      expect(repository.email, 'anna@example.com');
      expect(storedToken(), 'secret-old');
      identity
        ..isReachable = true
        ..answer = null;
      expect(await repository.accessToken(), startsWith('secret-access'));
    });
  }

  group('signing out:', () {
    test('ends the sign-in on the phone and at identity', () async {
      final repository = await openSignedIn();
      repository.ended.listen((_) => fail('the person knows it'));
      await repository.accessToken();

      await repository.signOut();

      expect(repository.email, isNull);
      expect(phone.signIn, isNull);
      expect(identity.refreshToken, isNull);
      expect(await outcome(repository.accessToken()), SignInProblem.ended);
    });

    test('without a connection', () async {
      final repository = await openSignedIn();
      identity.isReachable = false;

      await repository.signOut();

      expect(repository.email, isNull);
      expect(phone.signIn, isNull);
    });

    test('identity refuses', () async {
      final repository = await openSignedIn();
      identity.answer = http.Response('no', 503);
      final log = <String>[];

      await runZoned(
        repository.signOut,
        zoneSpecification: ZoneSpecification(
          print: (_, _, _, line) => log.add(line),
        ),
      );

      expect(repository.email, isNull);
      expect(phone.signIn, isNull);
      expect(log, ['SignInException: failed, identity says 503']);
    });

    test('a renewal that finishes later stores nothing', () async {
      final repository = await openSignedIn();
      repository.ended.listen((_) => fail('the person knows it'));
      final onTheWay = Completer<void>();
      identity.delay = onTheWay.future;
      final token = outcome(repository.accessToken());
      await pumpEventQueue();
      identity.delay = null;

      await repository.signOut();
      onTheWay.complete();

      expect(await token, SignInProblem.ended);
      expect(repository.email, isNull);
      expect(phone.signIn, isNull);
      expect(identity.refreshToken, isNull);
    });

    test('a renewal that is refused later leaves the next sign-in', () async {
      final repository = await openSignedIn();
      repository.ended.listen((_) => fail('it was another sign-in'));
      final onTheWay = Completer<void>();
      identity
        ..end()
        ..delay = onTheWay.future;
      final token = outcome(repository.accessToken());
      await pumpEventQueue();
      identity.delay = null;

      await repository.signOut();
      await repository.signIn(language: 'en');
      onTheWay.complete();

      expect(await token, SignInProblem.ended);
      await pumpEventQueue();
      expect(repository.email, 'anna@example.com');
      expect(storedToken(), identity.refreshToken);
    });

    test('a renewal that is being stored is deleted as well', () async {
      final repository = await openSignedIn();
      final storing = Completer<void>();
      phone.delay = storing.future;
      final token = outcome(repository.accessToken());
      await pumpEventQueue();

      final signingOut = repository.signOut();
      storing.complete();
      await signingOut;

      expect(await token, SignInProblem.ended);
      expect(phone.signIn, isNull);
      expect(await outcome(repository.accessToken()), SignInProblem.ended);
    });
  });
}
