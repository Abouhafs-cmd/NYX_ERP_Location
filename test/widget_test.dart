import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/main.dart';

void main() {
  testWidgets('NYX ERP Location app smoke test', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('NYX ERP Location'), findsOneWidget);
  });
}