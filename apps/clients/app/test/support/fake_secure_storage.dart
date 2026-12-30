import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';

/// The phone's encrypted storage, in memory. Like the real one, it does one
/// thing after the other.
class FakeSecureStorage extends TestFlutterSecureStoragePlatform {
  /// Puts it in place of the phone's, with what an earlier start has [stored]
  new install({String? stored}) : super({'sign-in': ?stored}) {
    FlutterSecureStoragePlatform.instance = this;
  }

  /// What an earlier start has stored for a person who signed in then
  static const signedIn =
      '{"refreshToken": "secret-old", "email": "anna@example.com"}';

  /// What it can no longer do
  Set<String> broken = const {};

  /// What it waits for before it writes
  Future<void>? delay;

  /// What it holds of a sign-in
  String? get signIn => data['sign-in'];

  Future<void> _last = Future.value();

  Future<T> _next<T>(String what, Future<T> Function() work) {
    final result = _last.then((_) {
      if (!broken.contains(what)) return work();
      throw PlatformException(code: 'broken', message: 'secret', details: data);
    });
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) => _next('read', () => super.read(key: key, options: options));

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) => _next('write', () async {
    await delay;
    await super.write(key: key, value: value, options: options);
  });

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) => _next('delete', () => super.delete(key: key, options: options));
}
