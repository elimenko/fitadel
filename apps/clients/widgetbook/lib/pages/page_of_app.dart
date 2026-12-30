import 'package:fitadel/daytime.dart';
import 'package:fitadel/main_pages.dart';
import 'package:fitadel/sign_in/sign_in.dart';
import 'package:fitadel/sign_in/sign_in_view_model.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// A page of the app with invented [data] in place of its repositories. The
/// time of the day stands still, so that the approved pictures do too.
///
/// A main page needs its place in the bar, whose buttons lead nowhere here.
Widget pageOfApp(
  Widget page, {
  int? inBar,
  Daytime daytime = .midday,
  SignInState signIn = const SignedIn('anna@example.com'),
  List<Override> data = const [],
}) => ProviderScope(
  overrides: [
    daytimeProvider.overrideWithValue(daytime),
    signInProvider.overrideWith(() => _InventedSignIn(signIn)),
    ...data,
  ],
  child: inBar == null
      ? page
      : MainPages(
          selected: inBar,
          onSelected: (_) {},
          onAddFood: () {},
          child: page,
        ),
);

/// Stays as it is, whatever people press
class _InventedSignIn(final SignInState _state) extends SignInViewModel {
  @override
  SignInState build() => _state;

  @override
  Future<void> signIn(Locale language) async {}

  @override
  void signOut() {}
}
