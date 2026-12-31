import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:fitadel/sign_in/browser.dart';
import 'package:fitadel/sign_in/sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:oauth2/oauth2.dart' as oauth2;

/// What identity gives the app
class const Tokens({
  /// For requests to Fitadel's services, until [accessEnds]
  required final String access,
  required final DateTime accessEnds,

  /// Gets the next tokens. It works once.
  required final String refresh,
});

/// A sign-in that has begun
typedef SignInAttempt = ({
  /// The page to show in the browser
  Uri page,

  /// Takes the address that the browser came back with, and gets the tokens
  /// and the email address of the account for it
  Future<({Tokens tokens, String email})> Function(Uri address) finish,
});

/// Fitadel's OpenID Provider, as the app uses it (ADR-0018).
///
/// Every error is a [SignInException], because those of `oauth2` contain the
/// whole answer, with the tokens in it.
class IdentityClient(Uri server, final http.Client _http) {
  static const _id = 'fitadel-android';

  final Uri _issuer = server.resolve('/oidc');

  Uri _at(String path) => Uri.parse('$_issuer/$path');

  /// Whether identity can be reached. Without a connection, the browser would
  /// only show an error page of its own.
  Future<bool> answers() async {
    try {
      final answer = await _http
          .get(_at('.well-known/openid-configuration'))
          .timeout(const Duration(seconds: 10));
      final content = jsonDecode(answer.body);
      // The page of a hotel's Wi-Fi is an answer, too
      return content is Map && content['issuer'] == '$_issuer';
    } on Exception {
      return false;
    }
  }

  /// Begins a sign-in, on pages in this language if identity speaks it
  SignInAttempt begin({required String language}) {
    final grant = oauth2.AuthorizationCodeGrant(
      _id,
      _at('auth'),
      _at('token'),
      httpClient: _http,
    );
    final page = grant.getAuthorizationUrl(
      returnAddress,
      scopes: const ['openid', 'email', 'offline_access', 'api'],
      state: _random(),
    );
    final nonce = _random();
    return (
      page: page.replace(
        queryParameters: {
          ...page.queryParameters,
          'nonce': nonce,
          // identity asks in any case. "consent" is for the refresh token,
          // which it leaves out when there is another prompt.
          'prompt': 'login consent',
          'ui_locales': language,
        },
      ),
      finish: (address) => _ask(() async {
        final client = await grant.handleAuthorizationResponse(
          address.queryParameters,
        );
        final answer = client.credentials;
        return (
          tokens: _tokensIn(answer),
          email: _emailIn(answer.idToken, nonce: nonce),
        );
      }),
    );
  }

  /// Exchanges a refresh token for new tokens.
  ///
  /// It waits longer than the other requests, because the answer holds the only
  /// token that still works. When it gives up, it also stops the request. The
  /// phone could send it later otherwise, after the next one, and identity ends
  /// a sign-in when a token comes twice.
  Future<Tokens> renew(String refreshToken) {
    final isOver = Completer<void>();
    final http = _StoppableClient(_http, isOver.future);
    return _ask(
      () async {
        final old = oauth2.Credentials(
          '',
          refreshToken: refreshToken,
          tokenEndpoint: _at('token'),
        );
        return _tokensIn(await old.refresh(identifier: _id, httpClient: http));
      },
      invalidGrant: .ended,
      patience: const Duration(minutes: 2),
    ).whenComplete(isOver.complete);
  }

  /// Ends the sign-in that a refresh token belongs to, with all of its tokens
  Future<void> revoke(String refreshToken) => _ask(() async {
    final answer = await _http.post(
      _at('token/revocation'),
      body: {'client_id': _id, 'token': refreshToken},
    );
    if (answer.statusCode != 200) {
      throw SignInException(.failed, 'identity says ${answer.statusCode}');
    }
  });

  Tokens _tokensIn(oauth2.Credentials answer) => switch (answer) {
    oauth2.Credentials(
      :final accessToken,
      :final expiration?,
      :final refreshToken?,
    ) =>
      Tokens(
        access: accessToken,
        accessEnds: expiration,
        refresh: refreshToken,
      ),
    _ => throw const FormatException(),
  };

  /// Checks an ID token and reads whose it is. OpenID Connect (Core, 3.1.3.7)
  /// allows to skip the signature of one that comes straight from identity.
  String _emailIn(String? idToken, {required String nonce}) {
    final claims = switch (idToken?.split('.')) {
      [_, final content, _] => jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(content))),
      ),
      _ => null,
    };
    if (claims is! Map<String, Object?>) throw const FormatException();

    void check(String claim, {required bool isRight}) {
      if (!isRight) {
        throw SignInException(.failed, 'the ID token has a wrong "$claim"');
      }
    }

    final end = claims['exp'];
    final now = clock.now().millisecondsSinceEpoch;
    check('iss', isRight: claims['iss'] == '$_issuer');
    check('aud', isRight: claims['aud'] == _id);
    check('nonce', isRight: claims['nonce'] == nonce);
    check('exp', isRight: end is int && now < end * 1000);
    final email = claims['email'];
    return email is String ? email : throw const FormatException();
  }

  /// Sends a request and turns every error into one of ours
  Future<T> _ask<T>(
    Future<T> Function() request, {
    SignInProblem invalidGrant = .failed,
    Duration patience = const Duration(seconds: 30),
  }) async {
    try {
      return await request().timeout(patience);
    } on SignInException {
      rethrow;
    } on oauth2.AuthorizationException catch (error) {
      throw SignInException(switch (error.error) {
        'access_denied' => .cancelled,
        'invalid_grant' => invalidGrant,
        _ => .failed,
      }, 'identity says ${error.error}');
    } on FormatException {
      throw const SignInException(.failed, "identity's answer is no use");
    } on Exception catch (error) {
      throw SignInException(.noConnection, '${error.runtimeType}');
    }
  }

  static String _random() {
    final random = Random.secure();
    return base64Url.encode(.generate(24, (_) => random.nextInt(256)));
  }
}

/// Sends requests that stop for good when [_stop] completes
class _StoppableClient(final http.Client _http, final Future<void> _stop)
    extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) => _http.send(
    http.AbortableRequest(request.method, request.url, abortTrigger: _stop)
      ..headers.addAll(request.headers)
      ..bodyBytes = (request as http.Request).bodyBytes,
  );
}
