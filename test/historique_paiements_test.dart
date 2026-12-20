import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:nyx_erp_location/database/database_helper.dart';
import 'package:nyx_erp_location/services/exceptions.dart';
import 'package:nyx_erp_location/services/historique_paiements_service.dart';
import 'package:nyx_erp_location/services/paiement_service.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('L’historique conserve l’annulation et relit les droits P2', () async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => DatabaseHelper.creerTables(db),
      ),
    );
    addTearDown(db.close);

    await db.insert('utilisateur', {
      'id': 1,
      'nom_utilisateur': 'employe_paiements',
      'mot_de_passe_hash': 'hash-test',
      'nom_complet': 'Employé test',
      'role': 'EMPLOYE',
      'p2_paiements': 1,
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
      'etat': 'EN_COURS',
    });

    final paiements = PaiementService(db, peutGererPaiements: (_) async => true);
    await paiements.enregistrer(1, 400, 'carte', 1);
    final service = HistoriquePaiementsService(db);

    final avant = await service.consulter(1, 1);
    final paiementId = avant.paiements.single['id'] as int;
    expect(avant.solde, 600.0);
    expect(avant.peutAnnuler, isTrue);

    await db.update('utilisateur', {'p2_paiements': 0}, where: 'id = 1');
    await expectLater(
      service.annuler(paiementId, 1),
      throwsA(anyOf(isA<StateError>(), isA<PermissionRefuseeException>())),
    );
    final apresRetrait = await service.consulter(1, 1);
    expect(apresRetrait.peutAnnuler, isFalse);
    expect(apresRetrait.paiements.single['annule'], 0);
    expect(apresRetrait.solde, 600.0);

    await db.update('utilisateur', {'p2_paiements': 1}, where: 'id = 1');
    await service.annuler(paiementId, 1);

    final apresAnnulation = await service.consulter(1, 1);
    expect(apresAnnulation.paiements.single['id'], paiementId);
    expect(apresAnnulation.paiements.single['annule'], 1);
    expect(apresAnnulation.paiements.single['annule_par'], 1);
    expect(apresAnnulation.paiements.single['annule_le'], isNotNull);
    expect(apresAnnulation.solde, 1000.0);

    await db.update('utilisateur', {'actif': 0}, where: 'id = 1');
    await expectLater(
      service.consulter(1, 1),
      throwsA(isA<PermissionRefuseeException>()),
    );
  });
}


