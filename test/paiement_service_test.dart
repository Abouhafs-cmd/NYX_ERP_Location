import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:nyx_erp_location/database/database_helper.dart';
import 'package:nyx_erp_location/services/paiement_service.dart';

void main() {
  late Database db;
  late PaiementService service;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => DatabaseHelper.creerTables(db),
      ),
    );

    // Deux employes de test. Seul le premier a la permission P2.
    for (final id in [1, 2]) {
      await db.insert('utilisateur', {
        'id': id,
        'nom_utilisateur': 'employe_test_$id',
        'mot_de_passe_hash': 'hash-test-$id',
        'nom_complet': 'Employe test $id',
        'role': 'EMPLOYE',
        'p2_paiements': id == 1 ? 1 : 0,
      });
    }

    await db.insert('vehicule', {
      'id': 1,
      'marque': 'Demo',
      'modele': 'Test',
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
      'frais_supplementaires': 100.0,
      'etat': 'EN_COURS',
    });

    service = PaiementService(
      db,
      peutGererPaiements: (userId) async {
        final utilisateurs = await db.query(
          'utilisateur',
          columns: ['p2_paiements'],
          where: 'id = ? AND actif = 1',
          whereArgs: [userId],
          limit: 1,
        );
        return utilisateurs.isNotEmpty &&
            utilisateurs.first['p2_paiements'] == 1;
      },
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('Enregistrer plusieurs paiements', () async {
    await service.enregistrer(1, 400, 'especes', 1);
    await service.enregistrer(1, 200, 'carte', 1);

    final paiements = await service.historique(1);

    expect(await service.totalPaye(1), 600.0);
    expect(await service.solde(1), 500.0);
    expect(
      paiements.map((p) => p['mode']),
      unorderedEquals(['ESPECES', 'CARTE']),
    );
  });

  test('Calculer le solde sans paiement', () async {
    expect(await service.solde(1), 1100.0);
  });

  test('Annuler sans supprimer le paiement', () async {
    await service.enregistrer(1, 400, 'especes', 1);
    final id = (await service.historique(1)).single['id'] as int;

    await service.annuler(id, 1);

    final historique = await service.historique(1);
    expect(historique, hasLength(1));
    expect(historique.single['annule'], 1);
    expect(historique.single['annule_par'], 1);
    expect(historique.single['annule_le'], isNotNull);
    expect(await service.totalPaye(1), 0.0);
    expect(await service.solde(1), 1100.0);
  });

  test('Modifier un paiement', () async {
    await service.enregistrer(1, 300, 'especes', 1);
    final id = (await service.historique(1)).single['id'] as int;

    await service.modifier(id, 450, 'carte', 1);

    final paiement = (await service.historique(1)).single;
    expect(paiement['mode'], 'CARTE');
    expect(paiement['enregistre_par'], 1);
    expect(await service.totalPaye(1), 450.0);
    expect(await service.solde(1), 650.0);
  });

  test('Refuser une action sans permission P2', () async {
    await service.enregistrer(1, 300, 'carte', 1);
    final id = (await service.historique(1)).single['id'] as int;

    await expectLater(service.annuler(id, 2), throwsStateError);
    await expectLater(service.modifier(id, 400, 'carte', 2), throwsStateError);

    expect(await service.totalPaye(1), 300.0);
  });

  test('Refuser un montant ou un mode invalide', () async {
    await expectLater(
      service.enregistrer(1, -100, 'carte', 1),
      throwsArgumentError,
    );
    await expectLater(
      service.enregistrer(1, 100, 'cheque', 1),
      throwsArgumentError,
    );

    expect(await service.historique(1), isEmpty);
  });
}
