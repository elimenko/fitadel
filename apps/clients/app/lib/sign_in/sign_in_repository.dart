import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fitadel/sign_in/browser.dart';
import 'package:fitadel/sign_in/identity_client.dart';
import 'package:fitadel/sign_in/sign_in.dart';
import 'package:fitadel/sign_in/sign_in_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Null in the web version, where nobody can sign in yet
final Provider<SignInRepository?> signInRepositoryProvider = Provider(
  (_) => throw UnimplementedError('main() opens it before the first page'),
);

/// The sign-in of the person who uses the app: gets it, keeps it, renews it and
/// ends it. Whoever needs an access token asks here.
class SignInRepository(
  final IdentityClient _identity,
  final SignInBrowser _browser,
  final SignInStorage _storage,

  /// The sign-in from the last time
  StoredSignIn? stored,
) {
  static Future<SignInRepository> open(
    IdentityClient identity,
    SignInBrowser browser,
    SignInStorage storage,
  ) async => SignInRepository(identity, browser, storage, await storage.read());

  StoredSignIn? _signIn = stored;

  /// The newest tokens. After a start there are none until they're needed.
  Tokens? _tokens;
  Future<String>? _renewal;

  /// On some phones an Auth Tab never gives an answer, which looks as if the
  /// person had closed it. After that, sign-ins open in an ordinary tab.
  bool _tabWasClosed = false;

  final _ended = StreamController<void>.broadcast();

  /// The email address of the person who is signed in
  String? get email => _signIn?.email;

  /// Tells when identity has ended the sign-in
  Stream<void> get ended => _ended.stream;

  /// Lets a person sign in, on pages in this language, and gives their email
  /// address
  Future<String> signIn({required String language}) async {
    if (!await _identity.answers()) {
      throw const SignInException(.noConnection, "identity doesn't answer");
    }
    final (:page, :finish) = _identity.begin(language: language);
    final address = await _browser.open(page, ordinaryTab: _tabWasClosed);
    if (address == null) {
      _tabWasClosed = true;
      throw const SignInException(.cancelled, 'the browser was closed');
    }
    final (:tokens, :email) = await finish(address);
    await _keep(tokens, email);
    return email;
  }

  /// Ends the sign-in, on the phone at once and at identity if it answers
  Future<void> signOut() async {
    final signIn = _signIn;
    await _forget();
    if (signIn == null) return;
    try {
      await _identity.revoke(signIn.refreshToken);
    } on SignInException catch (error) {
      // Nobody has its tokens any more, and they end by themselves
      debugPrint('$error');
    }
  }

  /// A token for requests to Fitadel's services
  Future<String> accessToken() async {
    final tokens = _tokens;
    if (tokens != null && clock.now().isBefore(tokens.accessEnds)) {
      return tokens.access;
    }
    return await renew().timeout(
      const Duration(seconds: 30),
      // Only whoever asked gives up. The renewal goes on, see IdentityClient.
      onTimeout: () =>
          throw const SignInException(.noConnection, 'no new token yet'),
    );
  }

  /// Gets a new access token, also while the last one is still good: only
  /// identity knows whether the sign-in has ended meanwhile.
  ///
  /// There is one renewal at a time, and everyone who asks gets its result,
  /// because a refresh token works only once.
  Future<String> renew() =>
      _renewal ??= _renew().whenComplete(() => _renewal = null);

  Future<String> _renew() async {
    final signIn = _signIn;
    if (signIn == null) throw _nobody;
    final Tokens tokens;
    try {
      tokens = await _identity.renew(signIn.refreshToken);
    } on SignInException catch (error) {
      if (error.problem == .ended && _signIn == signIn) {
        await _forget();
        _ended.add(null);
      }
      rethrow;
    }
    if (_signIn != signIn) throw _nobody;
    await _keep(tokens, signIn.email);
    return tokens.access;
  }

  /// Stores a refresh token before anyone gets the access token that came with
  /// it. If Android ended the app in between, the next start would otherwise
  /// use the old one again, and identity would end the sign-in.
  Future<void> _keep(Tokens tokens, String email) async {
    final before = _signIn;
    final signIn = (refreshToken: tokens.refresh, email: email);
    await _storage.write(signIn);
    if (_signIn != before) throw _nobody;
    _signIn = signIn;
    _tokens = tokens;
  }

  Future<void> _forget() async {
    _signIn = null;
    _tokens = null;
    await _storage.delete();
  }

  /// For requests that a person has left behind by signing out
  static const _nobody = SignInException(.ended, 'nobody is signed in');
}
