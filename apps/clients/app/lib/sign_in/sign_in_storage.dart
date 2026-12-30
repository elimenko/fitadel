import 'dart:convert';

import 'package:fitadel/report.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// What the phone keeps of a sign-in
typedef StoredSignIn = ({String refreshToken, String email});

/// Keeps the sign-in on the phone, encrypted with a key from Android's
/// Keystore. If the phone can't keep it, the person has to sign in again when
/// the app starts the next time.
class const SignInStorage() {
  static const _storage = FlutterSecureStorage();
  static const _key = 'sign-in';

  /// The sign-in from the last time. One that can't be read counts as none.
  Future<StoredSignIn?> read() async {
    try {
      final stored = await _storage.read(key: _key);
      if (stored == null) return null;
      return switch (jsonDecode(stored)) {
        {
          'refreshToken': final String refreshToken,
          'email': final String email,
        } =>
          (refreshToken: refreshToken, email: email),
        _ => throw const FormatException(),
      };
    } on Object catch (error, stack) {
      _report('reading', error, stack);
      await delete();
      return null;
    }
  }

  Future<void> write(StoredSignIn signIn) async {
    final content = jsonEncode({
      'refreshToken': signIn.refreshToken,
      'email': signIn.email,
    });
    try {
      await _storage.write(key: _key, value: content);
    } on Object catch (error, stack) {
      _report('keeping', error, stack);
    }
  }

  /// Also deletes what is still being written: the package does one thing after
  /// the other.
  Future<void> delete() async {
    try {
      await _storage.delete(key: _key);
    } on Object catch (error, stack) {
      _report('deleting', error, stack);
    }
  }

  /// Leaves out the error's message, which can contain what was read
  static void _report(String doing, Object error, StackTrace stack) =>
      report('$doing the sign-in', error.runtimeType, stack);
}
