import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:widgetbook/widgetbook.dart';

final backgroundUseCases = WidgetbookComponent(
  name: 'Background',
  useCases: [
    for (final (name, daytime) in [
      ('Morning', Daytime.morning),
      ('Midday', Daytime.midday),
      ('Evening', Daytime.evening),
      ('Night', Daytime.night),
    ])
      WidgetbookUseCase(
        name: name,
        builder: (_) =>
            AppBackground(daytime: daytime, child: const SizedBox.expand()),
      ),
    WidgetbookUseCase(
      name: 'Dimmed',
      builder: (_) => const AppBackground(
        daytime: .midday,
        dimmed: true,
        child: SizedBox.expand(),
      ),
    ),
  ],
);
