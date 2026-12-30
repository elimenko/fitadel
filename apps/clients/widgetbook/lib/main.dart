import 'package:fitadel_widgetbook/playground.dart';
import 'package:flutter/widgets.dart';

// Components need no Riverpod (ADR-0016), and pages bring their own scope
// ignore: riverpod_lint/missing_provider_scope
void main() => runApp(const Playground());
