import 'package:fitadel/sign_in/sign_in.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';

/// The private address of the app that the browser goes to after signing in.
/// identity knows it, and Android's manifest leads everything that begins with
/// `app.fitadel` to the app.
final Uri returnAddress = Uri(scheme: 'app.fitadel', path: '/signed-in');

/// The browser of the phone
abstract interface class SignInBrowser {
  /// Shows a page until it leads to [returnAddress], and gives that address
  /// with what was added to it. Null if the browser was closed before.
  ///
  /// The page opens in an Auth Tab, which gives the address to no other app.
  /// An ordinary tab is for the phones where that doesn't work.
  Future<Uri?> open(Uri page, {required bool ordinaryTab});
}

class const PhoneBrowser() implements SignInBrowser {
  @override
  Future<Uri?> open(Uri page, {required bool ordinaryTab}) async {
    try {
      final address = await FlutterWebAuth2.authenticate(
        url: '$page',
        callbackUrlScheme: returnAddress.scheme,
        options: FlutterWebAuth2Options(preferAuthTabs: !ordinaryTab),
      );
      return Uri.parse(address);
    } on PlatformException catch (error) {
      if (error.code == 'CANCELED') return null;
      throw SignInException(.failed, 'the browser says ${error.code}');
    }
  }
}
