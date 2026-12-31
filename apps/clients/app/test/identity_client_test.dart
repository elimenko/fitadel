/// How the app talks to identity. What people see of it is in
/// sign_in_test.dart.
library;

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fake_async/fake_async.dart';
import 'package:fitadel/sign_in/identity_client.dart';
import 'package:fitadel/sign_in/sign_in.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fake_identity.dart';

void main() {
  final server = Uri.parse('http://localhost:8080');
  late FakeIdentity identity;
  late IdentityClient client;

  setUp(() {
    identity = FakeIdentity();
    client = IdentityClient(server, identity.client);
  });

  /// Our own error, for this problem
  Matcher throwsProblem(SignInProblem problem, {String reason = ''}) => throwsA(
    isA<SignInException>()
        .having((error) => error.problem, 'problem', problem)
        .having((error) => error.reason, 'reason', contains(reason)),
  );

  /// Never answers, like a network that swallows everything
  IdentityClient withoutAnswer() =>
      IdentityClient(server, MockClient((_) => Completer<Never>().future));

  /// Expects a request to fail once there was no answer for this time
  void expectPatience(Duration patience, Future<void> Function() request) =>
      fakeAsync((time) {
        Object? error;
        unawaited(request().then((_) {}, onError: (Object it) => error = it));
        time.elapse(patience - const Duration(seconds: 1));
        expect(error, isNull);

        time.elapse(const Duration(seconds: 1));

        expect(error, isA<SignInException>());
        expect((error! as SignInException).problem, SignInProblem.noConnection);
      });

  group('looks whether identity answers:', () {
    test('it does', () async {
      expect(await client.answers(), isTrue);
    });

    test('no connection', () async {
      identity.isReachable = false;

      expect(await client.answers(), isFalse);
    });

    test('no answer for ten seconds', () {
      fakeAsync((time) {
        bool? answers;
        unawaited(withoutAnswer().answers().then((it) => answers = it));
        time.elapse(const Duration(seconds: 9));
        expect(answers, isNull);

        time.elapse(const Duration(seconds: 1));

        expect(answers, isFalse);
      });
    });

    for (final (what, answer) in [
      ("the page of a hotel's Wi-Fi", http.Response('<h1>Hello</h1>', 200)),
      ('another server', FakeIdentity.json({'issuer': 'https://a.example'})),
      ('a gateway without identity', http.Response('no upstream', 503)),
    ]) {
      test(what, () async {
        identity.answer = answer;

        expect(await client.answers(), isFalse);
      });
    }
  });

  group('signing in:', () {
    test('the page to open', () {
      final page = client.begin(language: 'ru').page;

      expect('$page', startsWith('http://localhost:8080/oidc/auth?'));
      expect(page.queryParameters, {
        'client_id': 'fitadel-android',
        'response_type': 'code',
        'redirect_uri': 'app.fitadel:/signed-in',
        'scope': 'openid email offline_access api',
        'prompt': 'login consent',
        'ui_locales': 'ru',
        'code_challenge_method': 'S256',
        'code_challenge': hasLength(43),
        'state': hasLength(32),
        'nonce': hasLength(32),
      });
    });

    test('every sign-in has secrets of its own', () {
      final first = client.begin(language: 'en').page.queryParameters;
      final second = client.begin(language: 'en').page.queryParameters;

      for (final secret in ['code_challenge', 'state', 'nonce']) {
        expect(first[secret], isNot(second[secret]), reason: secret);
      }
    });

    test('exchanges the code for tokens', () async {
      final (:page, :finish) = client.begin(language: 'en');

      final (:tokens, :email) = await finish(identity.signIn(page));

      expect(email, 'anna@example.com');
      expect(tokens.access, startsWith('secret-access'));
      expect(tokens.refresh, identity.refreshToken);
      final minutes = tokens.accessEnds.difference(DateTime.now()).inMinutes;
      expect(minutes, inInclusiveRange(8, 10));
      final (_, sent) = identity.requests.single;
      final proof = sha256.convert(utf8.encode(sent['code_verifier']!));
      expect(
        page.queryParameters['code_challenge'],
        base64Url.encode(proof.bytes).replaceAll('=', ''),
      );
    });

    test('An answer to a sign-in nobody started', () async {
      for (final state in [
        {'state': 'another'},
        const <String, String>{},
      ]) {
        final (:page, :finish) = client.begin(language: 'en');
        final back = identity.signIn(page);
        final forged = back.replace(
          queryParameters: {'code': back.queryParameters['code'], ...state},
        );

        await expectLater(finish(forged), throwsProblem(.failed));
      }
      expect(identity.requests, isEmpty, reason: 'it must not use the code');
    });

    test('"Cancel" on the page', () async {
      final (:page, :finish) = client.begin(language: 'en');

      await expectLater(
        finish(identity.cancel(page)),
        throwsProblem(.cancelled),
      );
    });

    test('any other error', () async {
      final (:page, :finish) = client.begin(language: 'en');
      final back = Uri(
        scheme: 'app.fitadel',
        path: '/signed-in',
        queryParameters: {
          'error': 'server_error',
          'state': page.queryParameters['state'],
        },
      );

      await expectLater(
        finish(back),
        throwsProblem(.failed, reason: 'server_error'),
      );
    });

    test('no answer for half a minute', () {
      final (:page, :finish) = withoutAnswer().begin(language: 'en');

      expectPatience(
        const Duration(seconds: 30),
        () => finish(identity.signIn(page)),
      );
    });

    test('a code that no longer works', () async {
      final (:page, :finish) = client.begin(language: 'en');
      final back = identity.signIn(page);
      identity.answer = FakeIdentity.json({
        'error': 'invalid_grant',
      }, status: 400);

      await expectLater(finish(back), throwsProblem(.failed));
    });

    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    for (final (what, claims, reason) in [
      ('from someone else', {'iss': 'https://a.example/oidc'}, '"iss"'),
      ('for another client', {'aud': 'fitadel-dev'}, '"aud"'),
      ('of another sign-in', {'nonce': 'another'}, '"nonce"'),
      ('without a nonce', {'nonce': null}, '"nonce"'),
      ('that has expired', {'exp': now - 1}, '"exp"'),
      ('without an end', {'exp': null}, '"exp"'),
      ('without an email address', {'email': null}, 'no use'),
    ]) {
      test('refuses an ID token $what', () async {
        identity.claims = claims;
        final (:page, :finish) = client.begin(language: 'en');

        await expectLater(
          finish(identity.signIn(page)),
          throwsProblem(.failed, reason: reason),
        );
      });
    }
  });

  group('renewing:', () {
    test('exchanges a refresh token for new tokens', () async {
      identity.refreshToken = 'secret-old';

      final tokens = await client.renew('secret-old');

      expect(tokens.access, startsWith('secret-access'));
      expect(tokens.refresh, identity.refreshToken);
      expect(tokens.refresh, isNot('secret-old'));
    });

    test('a refresh token that no longer works', () async {
      await expectLater(client.renew('secret-old'), throwsProblem(.ended));
    });

    test('no connection', () async {
      identity.isReachable = false;

      await expectLater(
        client.renew('secret-old'),
        throwsProblem(.noConnection),
      );
    });

    test('no answer for two minutes', () {
      expectPatience(
        const Duration(minutes: 2),
        () => withoutAnswer().renew('secret-old'),
      );
    });

    // The phone would still send it later, and use up the token
    test('stops the request when it gives up', () {
      final network = _Network();
      var isStopped = false;
      fakeAsync((time) {
        unawaited(
          IdentityClient(
            server,
            network,
          ).renew('secret-old').then<void>((_) {}, onError: (_) {}),
        );
        time.flushMicrotasks();
        final request = network.requests.single as http.Abortable;
        unawaited(request.abortTrigger!.then((_) => isStopped = true));
        time.elapse(const Duration(seconds: 119));
        expect(isStopped, isFalse);

        time.elapse(const Duration(seconds: 1));

        expect(isStopped, isTrue);
      });
    });
  });

  group('signing out:', () {
    test('ends the sign-in', () async {
      identity.refreshToken = 'secret-old';

      await client.revoke('secret-old');

      expect(identity.refreshToken, isNull);
      final (what, sent) = identity.requests.single;
      expect(what, 'token/revocation');
      expect(sent, {'client_id': 'fitadel-android', 'token': 'secret-old'});
    });

    for (final status in [429, 500, 503]) {
      test('identity refuses with $status', () async {
        identity.answer = http.Response('no', status);

        await expectLater(
          client.revoke('secret-old'),
          throwsProblem(.failed, reason: '$status'),
        );
      });
    }
  });

  test('no error holds a token or a code', () async {
    const good = {
      'access_token': 'secret-access',
      'token_type': 'Bearer',
      'expires_in': 600,
      'refresh_token': 'secret-refresh',
    };
    final messages = <String>[];
    Future<void> collect(Future<void> Function() request) async {
      try {
        await request();
      } on Object catch (error) {
        messages.add('$error');
      }
    }

    final broken = [
      http.Response('secret-access', 200),
      http.Response('secret-access', 502),
      FakeIdentity.json('secret-access'),
      for (final (name, value) in [
        ('access_token', ['secret-access']),
        ('token_type', 'secret-type'),
        ('expires_in', 'secret-time'),
        ('expires_in', null),
        ('refresh_token', ['secret-refresh']),
      ])
        FakeIdentity.json({...good, name: value}),
      FakeIdentity.json({'error': 5, ...good}, status: 400),
      FakeIdentity.json({
        'error': 'server_error',
        'error_description': 'secret-access',
      }, status: 400),
    ];
    for (final answer in broken) {
      identity.answer = answer;
      final (:page, :finish) = client.begin(language: 'en');
      await collect(() => finish(identity.signIn(page)));
      await collect(() => client.renew('secret-old'));
    }
    for (final idToken in [
      null,
      'secret',
      'secret.secret.secret',
      FakeIdentity.idToken({'nonce': 'secret'}),
    ]) {
      identity.answer = FakeIdentity.json({...good, 'id_token': idToken});
      final (:page, :finish) = client.begin(language: 'en');
      await collect(() => finish(identity.signIn(page)));
    }
    final (page: _, :finish) = client.begin(language: 'en');
    await collect(
      () =>
          finish(Uri.parse('app.fitadel:/signed-in?code=secret&state=secret')),
    );

    expect(messages, hasLength(broken.length * 2 + 4 + 1));
    for (final message in messages) {
      expect(message, startsWith('SignInException: failed, '));
      expect(message, isNot(contains('secret')));
    }
  });
}

/// Remembers what is sent, and never answers
class _Network extends http.BaseClient {
  final requests = <http.BaseRequest>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests.add(request);
    return Completer<Never>().future;
  }
}
