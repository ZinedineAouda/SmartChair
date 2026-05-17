import 'package:flutter_test/flutter_test.dart';
import 'package:smart_chair/main.dart';

void main() {
  testWidgets('App load smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SmartChairApp());

    // Verify that the Connect screen is shown.
    expect(find.text('SmartChair'), findsAtLeastNWidgets(1));
    expect(find.text('Connect to Chair'), findsOneWidget);
  });
}
