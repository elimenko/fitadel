import 'package:flutter/foundation.dart';

/// Writes to the phone's log that something went wrong while [doing] what the
/// app can go on without, for example "keeping the settings"
void report(String doing, Object error, StackTrace stack) =>
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'fitadel',
        context: ErrorDescription('while $doing'),
      ),
    );
