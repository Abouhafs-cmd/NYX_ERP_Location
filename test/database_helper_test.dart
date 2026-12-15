import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/database/database_helper.dart';
import 'package:nyx_erp_location/models/vehicule.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;

  setUp(() async {
    db = await openDatabase(
      inMemoryDatabasePath,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
    );
    await DatabaseHelper.creerTables(db);
  });

  tearDown(() async => db.close());

  test('les 5 tables sont créées', () async {
    final r = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' "
        "AND name NOT LIKE 'sqlite_%'");
    final noms = r.map((l) => l['name']).toSet();
    expect(noms,
        {'utilisateur', 'vehicule', 'client', 'deal', 'paiement'});
  });

  test('on peut insérer et relire un véhicule', () async {
    final v = Vehicule(
        marque: 'Dacia', modele: 'Logan', immatriculation: '1234-A-5',
        annee: 2022, tarifJournalier: 300);
    final id = await db.insert('vehicule', v.toMap()..remove('id'));
    final lu = await db.query('vehicule', where: 'id = ?', whereArgs: [id]);
    expect(Vehicule.fromMap(lu.first).marque, 'Dacia');
  });

  test('un Deal vers un véhicule inexistant est refusé', () async {
    expect(
      () => db.insert('deal', {
        'vehicule_id': 999, 'client_id': 999, 'cree_par': 999,
        'date_creation': '2026-12-14T10:00:00',
        'date_debut': '2026-12-20T10:00:00',
        'date_fin': '2026-12-22T10:00:00',
        'date_fin_initiale': '2026-12-22T10:00:00',
        'tarif_journalier': 300, 'montant_total': 600,
        'etat': 'RESERVEE',
      }),
      throwsA(isA<DatabaseException>()),
    );
  });
}
