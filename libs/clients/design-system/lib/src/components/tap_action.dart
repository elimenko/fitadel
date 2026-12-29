import 'package:flutter/foundation.dart';

/// What a tap on something that doesn't look like a button does. The label
/// replaces everything on it for screen readers: "1,375 kcal deficit, 57%.
/// Change burned calories".
typedef TapAction = ({String label, VoidCallback onTap});
