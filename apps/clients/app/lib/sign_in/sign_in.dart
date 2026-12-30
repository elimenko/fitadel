/// Where a person is with signing in. It decides which pages they see, see
/// `router.dart`.
sealed class const SignInState();

/// Nobody is signed in
class const SignedOut([
  /// Why, unless they never were or signed out themselves
  final SignInProblem? problem,
]) extends SignInState;

/// The browser is open, or the app waits for the server
class const SigningIn() extends SignInState;

class const SignedIn(
  /// The email address of the account
  final String email,
) extends SignInState;

/// The web version, where nobody can sign in yet
class const SignInComesLater() extends SignInState;

/// Why a sign-in didn't work, or no longer does
enum SignInProblem {
  /// The person closed the browser or pressed "Cancel" there
  cancelled,

  /// Fitadel can't be reached
  noConnection,

  /// It has ended: after a long break, or because of a new password
  ended,

  /// Anything else
  failed,
}

/// The app's only error about signing in. It never contains a token, a code or
/// an answer of the server, so it can be written to the phone's log.
class const SignInException(
  final SignInProblem problem,

  /// More about it, for the log
  final String reason,
) implements Exception {
  @override
  String toString() => 'SignInException: ${problem.name}, $reason';
}
