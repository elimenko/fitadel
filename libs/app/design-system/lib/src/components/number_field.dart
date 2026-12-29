import 'package:fitadel_design_system/src/app_theme.dart';
import 'package:fitadel_design_system/src/components/dot.dart';
import 'package:fitadel_design_system/src/components/number_input.dart';
import 'package:fitadel_design_system/src/generated/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A field for a whole number with its unit after it
class const NumberField({
  /// Null while the field is empty
  required final int? value,
  required final ValueChanged<int?> onChanged,

  /// What the number is, for screen readers. The words also stand next to it.
  required final String label,
  required final String unit,
  final int maxDigits = 4,

  /// For the number a form is about
  final bool large = false,

  /// The space kept for the unit, so that the fields of a form line up
  final double unitWidth = 34,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = MediaQuery.textScalerOf(context);
    return Row(
      mainAxisSize: .min,
      spacing: AppSpacing.sm,
      children: [
        SizedBox(
          // The padding, and four digits with the cursor
          width: 34 + text.scale(large ? 72 : 58),
          child: NumberInput(
            value: value,
            onChanged: onChanged,
            label: '$label, $unit',
            maxDigits: maxDigits,
            style: large ? AppTextStyles.figureLarge : AppTextStyles.field,
          ),
        ),
        ExcludeSemantics(child: _Unit(unit, minWidth: unitWidth)),
      ],
    );
  }
}

/// A row of a card with a number to type: "Protein [140] g"
class const NumberRow({
  required final String label,
  required final int? value,
  required final ValueChanged<int?> onChanged,
  required final String unit,

  /// Shows the colour of the nutrient this number is about
  final Color? dot,
  final int maxDigits = 4,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _FormRow(
    // The field has the same name
    label: ExcludeSemantics(child: Text(label)),
    dot: dot,
    number: NumberField(
      value: value,
      onChanged: onChanged,
      label: label,
      unit: unit,
      maxDigits: maxDigits,
    ),
  );
}

/// A row among [NumberRow]s for something nobody can type here: "Carbs, no
/// target"
class const ResultRow({
  required final String label,
  required final String value,
  final Color? dot,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: _FormRow(
      label: Text(label),
      dot: dot,
      number: Text(
        value,
        style: AppTextStyles.body.copyWith(color: context.colors.textSoft),
      ),
    ),
  );
}

class const _FormRow({
  required final Widget label,
  required final Widget number,
  final Color? dot,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final words = Row(
      spacing: AppSpacing.md,
      children: [
        if (dot case final dot?) Dot(dot),
        Flexible(
          child: DefaultTextStyle.merge(
            style: AppTextStyles.bodyStrong,
            child: label,
          ),
        ),
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        child: context.hasLargeText
            ? Column(
                mainAxisSize: .min,
                crossAxisAlignment: .start,
                children: [words, number],
              )
            : Row(
                spacing: AppSpacing.md,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs,
                      ),
                      child: words,
                    ),
                  ),
                  number,
                ],
              ),
      ),
    );
  }
}

/// What a number is measured in, in a column of its own
class const _Unit(final String unit, {required final double minWidth})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      minWidth: MediaQuery.textScalerOf(context).scale(minWidth),
    ),
    child: Text(
      unit,
      style: AppTextStyles.body.copyWith(color: context.colors.textSoft),
    ),
  );
}
