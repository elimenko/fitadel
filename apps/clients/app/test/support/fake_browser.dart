import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2_platform_interface/flutter_web_auth_2_platform_interface.dart';

/// The phone's browser, and the person in front of it
class FakeBrowser extends FlutterWebAuth2Platform {
  /// Puts it in place of the phone's
  new install(this.person) {
    FlutterWebAuth2Platform.instance = this;
  }

  /// What the person does with the page that opens. Gives the address that the
  /// browser goes to then, or null when they close it.
  FutureOr<Uri?> Function(Uri page) person;

  /// Whether each page so far opened in an Auth Tab, not in an ordinary one
  final authTabs = <bool>[];

  @override
  Future<String> authenticate({
    required String url,
    required String callbackUrlScheme,
    required Map<String, dynamic> options,
  }) async {
    authTabs.add(options['preferAuthTabs'] as bool);
    final address = await person(Uri.parse(url));
    if (address != null && address.isScheme(callbackUrlScheme)) {
      return '$address';
    }
    throw PlatformException(code: 'CANCELED', message: 'User canceled login');
  }

  @override
  Future<void> clearAllDanglingCalls() async {}
}
