import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// identity in memory, with the rules the app has to live with: a code and a
/// refresh token work once, and a refresh token used twice ends the sign-in.
///
/// Everything secret that it hands out contains the word "secret".
class FakeIdentity {
  static const _issuer = 'http://localhost:8080/oidc';

  late final http.Client client = MockClient(_receive);

  /// Whether the phone can reach it
  bool isReachable = true;

  /// What it answers instead of what it should
  http.Response? answer;

  /// What its answers wait for on their way to the phone, or how long the phone
  /// takes to notice that it can't reach it
  Future<void>? delay;

  /// What it writes into an ID token instead of what it should
  Map<String, Object?> claims = const {};

  /// Every request it got: what was asked, and what was sent along
  final requests = <(String, Map<String, String>)>[];

  /// The refresh token that works, as long as the person is signed in
  String? get refreshToken => _refreshTokens.lastOrNull;
  set refreshToken(String? token) => _refreshTokens
    ..clear()
    ..addAll([?token]);

  /// All of the sign-in so far, of which only the last one still works
  final _refreshTokens = <String>[];

  final _pages = <String, Map<String, String>>{};
  int _count = 0;

  /// The person signs in on this page. Gives the address that the browser
  /// goes to.
  Uri signIn(Uri page) {
    final code = 'secret-code-${++_count}';
    _pages[code] = page.queryParameters;
    return _back(page, {'code': code});
  }

  /// The person presses "Cancel" on this page
  Uri cancel(Uri page) => _back(page, {'error': 'access_denied'});

  /// The sign-in ends without the app, for example because of a new password
  void end() => _refreshTokens.clear();

  Uri _back(Uri page, Map<String, String> result) =>
      Uri.parse(page.queryParameters['redirect_uri']!).replace(
        queryParameters: {
          ...result,
          'state': page.queryParameters['state'],
          'iss': _issuer,
        },
      );

  Future<http.Response> _receive(http.Request request) async {
    final what = '${request.url}'.replaceFirst('$_issuer/', '');
    final sent = request.method == 'POST'
        ? request.bodyFields
        : const <String, String>{};
    requests.add((what, sent));
    if (!isReachable) {
      await delay;
      throw http.ClientException('Connection failed');
    }
    final result =
        answer ??
        switch (what) {
          '.well-known/openid-configuration' => json({'issuer': _issuer}),
          'token' => _token(sent),
          'token/revocation' => _revoke(sent),
          _ => http.Response('Not found', 404),
        };
    await delay;
    return result;
  }

  http.Response _token(Map<String, String> sent) {
    switch (sent) {
      case {
        'client_id': 'fitadel-android',
        'grant_type': 'authorization_code',
        'code': final code,
        'code_verifier': final verifier,
        'redirect_uri': 'app.fitadel:/signed-in',
      }:
        final page = _pages.remove(code);
        final hash = base64Url.encode(
          sha256.convert(utf8.encode(verifier)).bytes,
        );
        if (page?['code_challenge'] == hash.replaceAll('=', '')) {
          _refreshTokens.clear();
          return _tokens({
            'id_token': idToken({'nonce': page?['nonce'], ...claims}),
          });
        }
      case {
        'client_id': 'fitadel-android',
        'grant_type': 'refresh_token',
        'refresh_token': final token,
      }:
        if (token == refreshToken) return _tokens({});
        // Looks like theft
        if (_refreshTokens.contains(token)) end();
    }
    return json({'error': 'invalid_grant'}, status: 400);
  }

  http.Response _tokens(Map<String, Object?> more) {
    _refreshTokens.add('secret-refresh-${++_count}');
    return json({
      'access_token': 'secret-access-$_count',
      'token_type': 'Bearer',
      'expires_in': 600,
      'refresh_token': refreshToken,
      ...more,
    });
  }

  http.Response _revoke(Map<String, String> sent) {
    // Any token of the sign-in will do, also one that was used already. The
    // answer to any other is the same.
    if (sent case {'client_id': 'fitadel-android', 'token': final token}
        when _refreshTokens.contains(token)) {
      end();
    }
    return http.Response('', 200);
  }

  /// An ID token with these claims, and with what it should say in the others
  static String idToken([Map<String, Object?> claims = const {}]) {
    String part(Object? content) =>
        base64Url.encode(utf8.encode(jsonEncode(content))).replaceAll('=', '');
    final content = {
      'iss': _issuer,
      'aud': 'fitadel-android',
      'exp': clock.now().millisecondsSinceEpoch ~/ 1000 + 3600,
      'email': 'anna@example.com',
      ...claims,
    };
    return '${part({'alg': 'ES256'})}.${part(content)}.secret-signature';
  }

  static http.Response json(Object? content, {int status = 200}) =>
      http.Response(
        jsonEncode(content),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
}
