import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';
import 'package:fitadel_lints/src/no_raw_colors.dart';

/// The Dart analyzer loads this, because analysis_options.yaml in the root of
/// the repository lists the package under `plugins`.
final plugin = _FitadelLints();

class _FitadelLints extends Plugin {
  @override
  String get name => 'fitadel_lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerWarningRule(NoRawColors());
  }
}
