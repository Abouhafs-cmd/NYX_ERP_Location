import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:nyx_erp_location/services/paiement_service.dart';

void main() {
  late Database db;
  late PaiementService service;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);

    await db.execute('''
      CREATE TABLE deals (
        id INTEGER PRIMARY KEY,
        montant REAL NOT NULL,
        frais_supplementaires REAL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE paiements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        deal_id INTEGER NOT NULL,
        montant REAL NOT NULL,
        mode TEXT NOT NULL,
        date_paiement TEXT NOT NULL,
        auteur_id INTEGER NOT NULL,
        annule INTEGER DEFAULT 0,
        annule_par INTEGER,
        date_annulation TEXT,
        modifie_par INTEGER,
        date_modification TEXT
      )
    ''');

    await db.insert('deals', {
      'id': 1,
      'montant': 1000.0,
      'frais_supplementaires': 100.0,
    });

    service = PaiementService(
      db,
      peutGererPaiements: (userId) async => userId == 1,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('Enregistrer plusieurs paiements', () async {
    await service.enregistrer(1, 400, 'especes', 1);
    await service.enregistrer(1, 200, 'carte', 1);

    expect(await service.totalPaye(1), 600.0);
    expect(await service.solde(1), 500.0);
    expect(await service.historique(1), hasLength(2));
  });

  test('Calculer le solde sans paiement', () async {
    expect(await service.solde(1), 1100.0);
  });

  test('Annuler sans supprimer le paiement', () async {
    await service.enregistrer(1, 400, 'carte', 1);

    final paiements = await service.historique(1);
    final id = paiements.first['id'] as int;

    await service.annuler(id, 1);

    final historique = await service.historique(1);

    expect(historique, hasLength(1));
    expect(historique.first['annule'], 1);
    expect(historique.first['annule_par'], 1);
    expect(historique.first['date_annulation'], isNotNull);
    expect(await service.solde(1), 1100.0);
  });

  test('Modifier un paiement', () async {
    await service.enregistrer(1, 300, 'especes', 2);

    final paiements = await service.historique(1);
    final id = paiements.first['id'] as int;

    await service.modifier(id, 450, 'carte', 1);

    final historique = await service.historique(1);

    expect(historique.first['modifie_par'], 1);
    expect(historique.first['mode'], 'carte');
    expect(await service.totalPaye(1), 450.0);
    expect(await service.solde(1), 650.0);
  });

  test('Refuser une action sans permission P2', () async {
    await service.enregistrer(1, 300, 'carte', 2);

    final paiements = await service.historique(1);
    final id = paiements.first['id'] as int;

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
