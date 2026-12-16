import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:nyx_erp_location/database/database_helper.dart';
import 'package:nyx_erp_location/screens/retour_vehicule_screen.dart';
import 'package:nyx_erp_location/screens/retour_vehicule_screen_reel.dart';
import 'package:nyx_erp_location/services/paiement_service.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test(
    'T-10 : enregistre le retour, le kilométrage et le nouveau solde',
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
        'nom_utilisateur': 'employe_retour',
        'mot_de_passe_hash': 'hash-test',
        'nom_complet': 'Employé test',
        'role': 'EMPLOYE',
        'p1_montants': 1,
      });

      await db.insert('vehicule', {
        'id': 1,
        'marque': 'Démo',
        'modele': 'Test',
        'immatriculation': 'DEMO-1',
        'annee': 2025,
        'tarif_journalier': 500.0,
        'kilometrage': 42000,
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

      final paiements = PaiementService(
        db,
        peutGererPaiements: (_) async => false,
      );
      await paiements.enregistrer(1, 400, 'carte', 1);

      expect(await lireSoldePourRetour(1), 600.0);

      final dateRetour = DateTime(2026, 12, 17, 12, 15);
      await enregistrerRetourReel(
        dealId: 1,
        utilisateurId: 1,
        retour: RetourSaisi(
          dateRetour: dateRetour,
          kmRetour: 42350,
          note: 'Inspection effectuée',
          fraisSupplementaires: 50,
        ),
      );

      final deal = (await db.query('deal')).single;
      final vehicule = (await db.query('vehicule')).single;

      expect(deal['etat'], 'TERMINEE');
      expect(
        DateTime.parse(deal['date_retour_reelle'] as String).toUtc(),
        dateRetour.toUtc(),
      );
      expect(deal['km_retour'], 42350);
      expect(deal['note_retour'], 'Inspection effectuée');
      expect(deal['frais_supplementaires'], 50.0);
      expect(deal['retour_par'], 1);
      expect(vehicule['kilometrage'], 42350);
      expect(vehicule['indisponible'], 0);
      expect(await lireSoldePourRetour(1), 650.0);
    },
  );
}
