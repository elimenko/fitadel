import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The hour at which each part of the day begins
const Map<Daytime, int> _begins = {
  .morning: 5,
  .midday: 11,
  .evening: 17,
  .night: 22,
};

/// The part of the day by the phone's clock. Every page shows its sky.
final Provider<Daytime> daytimeProvider = Provider((ref) {
  final now = clock.now();
  final next = _begins.values.firstWhere(
    (hour) => hour > now.hour,
    orElse: () => 24 + _begins.values.first,
  );
  final timer = Timer(
    DateTime(now.year, now.month, now.day, next).difference(now),
    ref.invalidateSelf,
  );
  // A phone that slept has stopped the timer, and may be in another time zone
  final app = AppLifecycleListener(onShow: ref.invalidateSelf);
  ref
    ..onDispose(timer.cancel)
    ..onDispose(app.dispose);

  return _begins.entries
      .lastWhere(
        (part) => now.hour >= part.value,
        // Before the morning it's still the night of the day before
        orElse: () => _begins.entries.last,
      )
      .key;
});
