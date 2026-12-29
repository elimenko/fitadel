import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

/// Colours come from the theme, so that they are right in every theme and their
/// contrast is tested (ADR-0017). A colour written into a widget is neither.
class NoRawColors extends AnalysisRule {
  new()
    : super(
        name: 'no_raw_colors',
        description: 'Use the colours of the theme instead of raw values.',
      );

  static const code = LintCode(
    'no_raw_colors',
    'A raw colour is the same in every theme, and nobody tests its contrast.',
    correctionMessage:
        "Use a colour of the theme, 'context.colors', or add a design token.",
  );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    if (!context.isInLibDir) return;
    final visitor = _Visitor(this);
    registry
      ..addInstanceCreationExpression(this, visitor)
      ..addDotShorthandConstructorInvocation(this, visitor)
      ..addPrefixedIdentifier(this, visitor)
      ..addPropertyAccess(this, visitor);
  }
}

class _Visitor(final AnalysisRule rule) extends SimpleAstVisitor<void> {
  /// Classes that make a colour from numbers
  static const _colorTypes = {'Color', 'HSLColor', 'HSVColor'};

  /// Material's and Cupertino's lists of ready-made colours
  static const _palettes = {'Colors', 'CupertinoColors'};

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) =>
      _checkConstructor(node, node.constructorName.element);

  @override
  void visitDotShorthandConstructorInvocation(
    DotShorthandConstructorInvocation node,
  ) => _checkConstructor(node, node.constructorName.element);

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) =>
      _checkPalette(node, node.prefix.element, node.identifier.name);

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.target case PrefixedIdentifier(:final identifier)) {
      _checkPalette(node, identifier.element, node.propertyName.name);
    }
  }

  void _checkConstructor(AstNode node, Element? constructor) {
    if (_colorTypes.contains(constructor?.enclosingElement?.name)) {
      rule.reportAtNode(node);
    }
  }

  void _checkPalette(AstNode node, Element? palette, String color) {
    // Transparent is the absence of a colour
    if (palette is ClassElement &&
        _palettes.contains(palette.name) &&
        color != 'transparent') {
      rule.reportAtNode(node);
    }
  }
}
