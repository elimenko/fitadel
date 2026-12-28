import 'package:fitadel_design_system/src/components/app_icons.dart';
import 'package:fitadel_design_system/src/components/number_field.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// An amount to type, or to change in steps
class const AmountStepper({
  required final int? value,
  required final ValueChanged<int?> onChanged,

  /// How much one press changes
  required final int step,
  required final String label,
  required final String unit,

  /// The words of the two buttons for screen readers: "10 g less"
  required final String lessLabel,
  required final String moreLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final amount = value ?? 0;
    return Row(
      mainAxisSize: .min,
      spacing: AppSpacing.sm,
      children: [
        IconButton.outlined(
          onPressed: amount > step ? () => onChanged(amount - step) : null,
          tooltip: lessLabel,
          icon: const AppIcon(AppIcons.remove),
        ),
        NumberField(
          value: value,
          onChanged: onChanged,
          label: label,
          unit: unit,
          unitWidth: 0,
        ),
        IconButton.outlined(
          onPressed: () => onChanged(amount + step),
          tooltip: moreLabel,
          icon: const AppIcon(AppIcons.add),
        ),
      ],
    );
  }
}
