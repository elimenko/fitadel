import 'package:fitadel_design_system/fitadel_design_system.dart';
import 'package:fitadel_widgetbook/examples/diary.dart';
import 'package:fitadel_widgetbook/examples/example_days.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

final pageUseCases = WidgetbookComponent(
  name: 'Page',
  useCases: [
    WidgetbookUseCase(
      name: 'Scrolling a long page',
      builder: (_) => const _ScrolledPage(
        offset: 310,
        child: _OnPhone(child: DiaryExample(usualDay)),
      ),
    ),
    WidgetbookUseCase(
      name: 'With a footer',
      builder: (_) => AppPage(
        daytime: .midday,
        header: const PageHeader('Goals'),
        footer: MainButton(onPressed: () {}, child: const Text('Set a goal')),
        children: const [
          Text('There is no goal yet.', style: AppTextStyles.body),
        ],
      ),
    ),
  ],
);

/// A page that opens in its middle
class const _ScrolledPage({
  required final double offset,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_ScrolledPage> createState() => _ScrolledPageState();
}

class _ScrolledPageState extends State<_ScrolledPage> {
  late final _controller = ScrollController(initialScrollOffset: widget.offset);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PrimaryScrollController(
    controller: _controller,
    automaticallyInheritForPlatforms: TargetPlatform.values.toSet(),
    child: widget.child,
  );
}

/// A page below the clock and the battery that a phone draws on top of it
class const _OnPhone({required final Widget child}) extends StatelessWidget {
  static const double _statusBar = 40;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(padding: const EdgeInsets.only(top: _statusBar)),
        child: child,
      ),
      IgnorePointer(
        child: ExcludeSemantics(
          child: MediaQuery.withNoTextScaling(
            child: Container(
              height: _statusBar,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
              child: Row(
                mainAxisAlignment: .spaceBetween,
                children: [
                  const Text('9:41', style: AppTextStyles.labelStrong),
                  Container(
                    width: 24,
                    height: 12,
                    decoration: BoxDecoration(
                      border: Border.all(color: context.colors.text),
                      borderRadius: BorderRadius.circular(AppSpacing.xs),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
