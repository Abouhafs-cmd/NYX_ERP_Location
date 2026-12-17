import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/main.dart';

void main() {
  testWidgets('NYX ERP Location displays login when admin exists', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp(needsInitialAdminCheck: () async => false));

    await tester.pumpAndSettle();

    expect(find.text('NYX ERP Location'), findsOneWidget);
    expect(find.text("Nom d'utilisateur"), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
  });

  testWidgets('NYX ERP Location displays initial admin setup', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp(needsInitialAdminCheck: () async => true));

    await tester.pumpAndSettle();

    expect(find.text('NYX ERP Location'), findsOneWidget);
    expect(find.text('Configuration initiale'), findsOneWidget);
    expect(find.text('Créer le compte administrateur'), findsOneWidget);
  });
}
