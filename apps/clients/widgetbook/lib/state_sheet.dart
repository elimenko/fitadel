import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:flutter/widgets.dart';

/// A page with the states of a component below each other, each with its name
class const StateSheet(final Map<String, Widget> states, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppPage(
    daytime: .midday,
    dimmed: true,
    children: [
      for (final MapEntry(key: name, value: state) in states.entries)
        Column(
          crossAxisAlignment: .stretch,
          spacing: AppSpacing.sm,
          children: [
            Text(
              name,
              style: AppTextStyles.label.copyWith(
                color: context.colors.textSoft,
              ),
            ),
            state,
          ],
        ),
    ],
  );
}
