import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/main.dart';
import 'package:nyx_erp_location/ui/nyx_layout.dart';

void main() {
  for (final size in [const Size(390, 844), const Size(1280, 800)]) {
    testWidgets('Connexion NYX adaptée à la taille $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MyApp(needsInitialAdminCheck: () async => false),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NyxAuthLayout), findsOneWidget);
      expect(find.byType(NyxIllustration), findsOneWidget);
      expect(find.text("Nom d'utilisateur"), findsOneWidget);
      expect(find.text('Se connecter'), findsOneWidget);
      await tester.ensureVisible(find.text('Se connecter'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Configuration initiale sur écran mobile', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MyApp(needsInitialAdminCheck: () async => true),
    );
    await tester.pumpAndSettle();
    expect(find.text('Configuration initiale'), findsOneWidget);
    expect(find.text('Confirmer le mot de passe'), findsOneWidget);
    await tester.ensureVisible(find.text('Créer le compte administrateur'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
