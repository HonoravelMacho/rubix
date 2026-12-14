import 'package:flutter_test/flutter_test.dart';
import 'package:rubix/main.dart';

void main() {
  testWidgets('RubixApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const RubixApp());
    expect(find.byType(RubixApp), findsOneWidget);
  });
}
