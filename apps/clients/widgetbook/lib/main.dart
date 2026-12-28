import 'package:fitadel_widgetbook/playground.dart';
import 'package:flutter/widgets.dart';

// Components take plain values, so the playground needs no Riverpod (ADR-0016)
// ignore: riverpod_lint/missing_provider_scope
void main() => runApp(const Playground());
