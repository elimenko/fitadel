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
