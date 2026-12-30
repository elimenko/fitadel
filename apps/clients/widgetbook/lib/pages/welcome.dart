import 'package:fitadel/sign_in/sign_in.dart';
import 'package:fitadel/sign_in/sign_in_view_model.dart';
import 'package:fitadel/sign_in/welcome_page.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/pages/page_of_app.dart';
import 'package:flutter/widgets.dart';
import 'package:widgetbook/widgetbook.dart';

final welcomeUseCases = WidgetbookComponent(
  name: 'Welcome',
  useCases: [
    WidgetbookUseCase(
      name: 'The first start',
      builder: (_) => _welcome(const SignedOut()),
    ),
    WidgetbookUseCase(
      name: 'While they sign in',
      builder: (_) => _welcome(const SigningIn(), daytime: .night),
    ),
    WidgetbookUseCase(
      name: 'After a long break',
      builder: (_) => _welcome(const SignedOut(.ended)),
    ),
    WidgetbookUseCase(
      name: 'No connection',
      builder: (context) => Localizations.override(
        context: context,
        locale: const Locale('ru'),
        child: _welcome(const SignedOut(.noConnection), daytime: .morning),
      ),
    ),
    WidgetbookUseCase(
      name: 'An answer to a sign-in nobody started',
      builder: (_) => _welcome(const SignedOut(.failed), daytime: .evening),
    ),
    WidgetbookUseCase(
      name: 'The web version',
      builder: (_) => _welcome(const SignInComesLater(), daytime: .evening),
    ),
  ],
);

Widget _welcome(SignInState state, {Daytime daytime = .midday}) => pageOfApp(
  const WelcomePage(),
  daytime: daytime,
  data: [signInProvider.overrideWith(() => _InventedSignIn(state))],
);

/// Stays as it is, whatever people press
class _InventedSignIn(final SignInState _state) extends SignInViewModel {
  @override
  SignInState build() => _state;

  @override
  Future<void> signIn(Locale language) async {}
}
