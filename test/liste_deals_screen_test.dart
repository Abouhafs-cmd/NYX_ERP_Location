import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:nyx_erp_location/database/database_helper.dart';
import 'package:nyx_erp_location/models/enums.dart';
import 'package:nyx_erp_location/screens/liste_deals_screen.dart' as demo;
import 'package:nyx_erp_location/screens/liste_deals_screen_reel.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  testWidgets('Filtre les Deals et actualise la liste après un retour', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1024, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    demo.main();
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'En cours'));
    await tester.pumpAndSettle();

    expect(find.text('Yassine Démo'), findsOneWidget);
    expect(find.text('Sara Démo'), findsNothing);

    await tester.tap(find.text('Retour du véhicule'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '42350');
    final enregistrer = find.text('Enregistrer le retour');
    await tester.ensureVisible(enregistrer);
    await tester.tap(enregistrer);
    await tester.pumpAndSettle();

    expect(find.text('Simulation terminée'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Aucun Deal dans cet état.'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Terminée'));
    await tester.pumpAndSettle();

    expect(find.text('Yassine Démo'), findsOneWidget);
    expect(find.text('Retour du véhicule'), findsNothing);
  });

  test(
    'La liste SQLite inclut le Deal terminé avec son client et son véhicule',
    () async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, version) => DatabaseHelper.creerTables(db),
        ),
      );
      addTearDown(db.close);
      DatabaseHelper.instance.utiliserBase(db);

      await db.insert('utilisateur', {
        'id': 1,
        'nom_utilisateur': 'employe_liste',
        'mot_de_passe_hash': 'hash-test',
        'nom_complet': 'Employé test',
        'role': 'EMPLOYE',
      });

      await db.insert('vehicule', {
        'id': 1,
        'marque': 'Dacia',
        'modele': 'Logan',
        'immatriculation': 'DEMO-1',
        'annee': 2025,
        'tarif_journalier': 500.0,
      });

      await db.insert('client', {
        'id': 1,
        'nom': 'Test',
        'prenom': 'Client',
        'date_naissance': '1990-01-01',
        'cin': 'CIN-TEST',
        'telephone': '0600000000',
        'numero_permis': 'PERMIS-TEST',
        'expiration_permis': '2030-01-01',
      });

      await db.insert('deal', {
        'id': 1,
        'vehicule_id': 1,
        'client_id': 1,
        'cree_par': 1,
        'date_creation': '2026-12-14T09:00:00',
        'date_debut': '2026-12-15T10:00:00',
        'date_fin': '2026-12-17T10:00:00',
        'date_fin_initiale': '2026-12-17T10:00:00',
        'tarif_journalier': 500.0,
        'montant_total': 1000.0,
        'etat': 'TERMINEE',
        'date_retour_reelle': '2026-12-17T10:00:00',
        'km_retour': 42350,
        'retour_par': 1,
      });

      final ligne = (await chargerListeDeals()).single;

      expect(ligne.client, 'Client Test');
      expect(ligne.vehicule, 'Dacia Logan · DEMO-1');
      expect(ligne.deal.etat, EtatDeal.terminee);
    },
  );
}
