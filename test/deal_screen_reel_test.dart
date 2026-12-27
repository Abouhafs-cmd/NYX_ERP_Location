import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:nyx_erp_location/database/database_helper.dart';
import 'package:nyx_erp_location/models/client.dart';
import 'package:nyx_erp_location/models/deal.dart';
import 'package:nyx_erp_location/models/vehicule.dart';
import 'package:nyx_erp_location/screens/deal_screen.dart';
import 'package:nyx_erp_location/screens/deal_screen_reel.dart';
import 'package:nyx_erp_location/services/deal_service.dart';

void main() {
  late Database db;
  late Client client;
  late DealService dealService;
  late Deal brouillon;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => DatabaseHelper.creerTables(db),
      ),
    );

    DatabaseHelper.instance.utiliserBase(db);

    await db.insert('utilisateur', {
      'id': 1,
      'nom_utilisateur': 'employe_test',
      'mot_de_passe_hash': 'hash-test',
      'nom_complet': 'Employe test',
      'role': 'EMPLOYE',
      'p2_paiements': 1,
    });

    await db.insert('vehicule', {
      'id': 1,
      'marque': 'Demo',
      'modele': 'Test',
      'immatriculation': 'DEMO-1',
      'annee': 2025,
      'tarif_journalier': 300.0,
    });

    await db.insert('client', {
      'id': 1,
      'nom': 'Test',
      'prenom': 'Client',
      'date_naissance': '1990-01-01',
      'cin': 'CIN-TEST',
      'telephone': '0600000000',
      'numero_permis': 'PERMIS-TEST',
      'expiration_permis': '2026-12-21T00:00:00.000',
    });

    final vehicule = Vehicule.fromMap((await db.query('vehicule')).single);
    client = Client.fromMap((await db.query('client')).single);
    dealService = DealService();

    brouillon = dealService.preparer(
      vehicule: vehicule,
      client: client,
      debut: DateTime(2026, 12, 20, 10),
      fin: DateTime(2026, 12, 22, 12),
      utilisateurId: 1,
      locationDirecte: true,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('Officialiser enregistre le Deal et ses deux paiements', () async {
    final id = await enregistrerDealEtPaiements(
      dealService: dealService,
      brouillon: brouillon,
      client: client,
      paiements: const [
        PaiementBrouillon(20000, 'especes'),
        PaiementBrouillon(30000, 'Carte'),
      ],
    );

    final deal = (await db.query('deal')).single;
    final paiements = await db.query('paiement', orderBy: 'id');

    expect(deal['id'], id);
    expect(deal['etat'], 'EN_COURS');
    expect(deal['permis_ignore'], 1);
    expect(paiements.map((paiement) => paiement['deal_id']), [id, id]);
    expect(paiements.map((paiement) => paiement['montant']), [200.0, 300.0]);
    expect(paiements.map((paiement) => paiement['mode']), ['ESPECES', 'CARTE']);
  });

  test(
    'Un paiement invalide annule le Deal et les paiements precedents',
    () async {
      await expectLater(
        enregistrerDealEtPaiements(
          dealService: dealService,
          brouillon: brouillon,
          client: client,
          paiements: const [
            PaiementBrouillon(20000, 'Carte'),
            PaiementBrouillon(0, 'especes'),
          ],
        ),
        throwsArgumentError,
      );

      expect(await db.query('deal'), isEmpty);
      expect(await db.query('paiement'), isEmpty);
    },
  );
}
