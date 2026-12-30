import 'dart:async';

import 'package:fitadel/report.dart';
import 'package:fitadel/sign_in/sign_in.dart';
import 'package:fitadel/sign_in/sign_in_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final NotifierProvider<SignInViewModel, SignInState> signInProvider =
    NotifierProvider(SignInViewModel.new);

/// Whether someone is signed in, and signs them in and out
class SignInViewModel extends Notifier<SignInState> {
  @override
  SignInState build() {
    final repository = ref.watch(signInRepositoryProvider);
    if (repository == null) return const SignInComesLater();

    final ended = repository.ended.listen(
      (_) => state = const SignedOut(.ended),
    );
    // Each time the app opens, it looks whether the sign-in has ended meanwhile
    unawaited(_look(repository));
    final app = AppLifecycleListener(onShow: () => _look(repository));
    ref
      ..onDispose(ended.cancel)
      ..onDispose(app.dispose);

    final email = repository.email;
    return email == null ? const SignedOut() : SignedIn(email);
  }

  /// No page waits for the answer, and without a connection the person stays
  /// signed in
  static Future<void> _look(SignInRepository repository) async {
    if (repository.email == null) return;
    try {
      await repository.accessToken();
    } on SignInException catch (error) {
      debugPrint('$error');
    }
  }

  /// Lets a person sign in in the browser, on pages in this language
  Future<void> signIn(Locale language) async {
    final repository = ref.read(signInRepositoryProvider);
    if (repository == null || state is SigningIn) return;
    state = const SigningIn();
    try {
      final email = await repository.signIn(language: language.toLanguageTag());
      state = SignedIn(email);
    } on SignInException catch (error) {
      debugPrint('$error');
      state = SignedOut(error.problem);
    } on Object catch (error, stack) {
      // Whatever it was, they have to be able to try again. Only its type is
      // reported, because its message could contain the browser's answer.
      report('signing in', error.runtimeType, stack);
      state = const SignedOut(.failed);
    }
  }

  /// Signs the person out. They don't wait for the server.
  void signOut() {
    unawaited(ref.read(signInRepositoryProvider)?.signOut());
    state = const SignedOut();
  }
}
