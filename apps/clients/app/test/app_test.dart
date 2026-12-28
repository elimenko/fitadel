import 'package:fitadel/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('starts', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FitadelApp()));

    expect(find.text('Fitadel'), findsOneWidget);
  });
}
