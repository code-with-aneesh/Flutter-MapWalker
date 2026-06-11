import 'package:flutter_test/flutter_test.dart';
import 'package:mapwalker/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MapWalkerApp());
    expect(find.text('MapWalker'), findsOneWidget);
  });
}
