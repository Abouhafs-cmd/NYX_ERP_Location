import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/database/client_repository.dart';
import 'package:nyx_erp_location/database/database_helper.dart';
import 'package:nyx_erp_location/database/deal_repository.dart';
import 'package:nyx_erp_location/database/paiement_repository.dart';
import 'package:nyx_erp_location/database/utilisateur_repository.dart';
import 'package:nyx_erp_location/database/vehicule_repository.dart';
import 'package:nyx_erp_location/models/client.dart';
import 'package:nyx_erp_location/models/deal.dart';
import 'package:nyx_erp_location/models/enums.dart';
import 'package:nyx_erp_location/models/paiement.dart';
import 'package:nyx_erp_location/models/utilisateur.dart';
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
    DatabaseHelper.instance.utiliserBase(db);
  });

  tearDown(() async => db.close());

  test('parcours complet : utilisateur, véhicule, client, deal, paiement',
      () async {
    final uId = await UtilisateurRepository().inserer(Utilisateur(
        nomUtilisateur: 'admin',
        motDePasseHash: 'x',
        nomComplet: 'Admin',
        role: Role.admin));

    final vId = await VehiculeRepository().inserer(Vehicule(
        marque: 'Dacia',
        modele: 'Logan',
        immatriculation: '1234-A-5',
        annee: 2022,
        tarifJournalier: 300));

    final cId = await ClientRepository().inserer(Client(
        nom: 'Alami',
        prenom: 'Sara',
        dateNaissance: DateTime(1998, 5, 1),
        cin: 'AB123456',
        telephone: '0612345678',
        numeroPermis: 'P1',
        expirationPermis: DateTime(2030, 1, 1)));

    final dId = await DealRepository().inserer(Deal(
        vehiculeId: vId,
        clientId: cId,
        creePar: uId,
        dateCreation: DateTime(2026, 12, 14, 10),
        dateDebut: DateTime(2026, 12, 20, 10),
        dateFin: DateTime(2026, 12, 22, 10),
        dateFinInitiale: DateTime(2026, 12, 22, 10),
        tarifJournalier: 300,
        montantTotal: 600,
        etat: EtatDeal.reservee));

    await PaiementRepository().inserer(Paiement(
        dealId: dId,
        enregistrePar: uId,
        montant: 200,
        date: DateTime(2026, 12, 14, 11),
        mode: ModePaiement.especes));

    final deal = await DealRepository().lireParId(dId);
    expect(deal!.etat, EtatDeal.reservee);
    expect((await DealRepository().lireParVehicule(vId)).length, 1);
    expect((await PaiementRepository().lireParDeal(dId)).first.montant, 200);
    expect((await ClientRepository().lireParCin('AB123456'))!.nom, 'Alami');
    expect((await UtilisateurRepository().lireParNom('admin'))!.estAdmin,
        true);
  });

  test('un CIN en double est refusé', () async {
    final repo = ClientRepository();
    Client c(String cin) => Client(
        nom: 'A',
        prenom: 'B',
        dateNaissance: DateTime(2000),
        cin: cin,
        telephone: '0600000000',
        numeroPermis: 'P',
        expirationPermis: DateTime(2030));
    await repo.inserer(c('AB1'));
    expect(() => repo.inserer(c('AB1')), throwsA(isA<DatabaseException>()));
  });

  test('modifier un véhicule', () async {
    final repo = VehiculeRepository();
    final id = await repo.inserer(Vehicule(
        marque: 'Dacia',
        modele: 'Logan',
        immatriculation: '1-A-1',
        annee: 2020,
        tarifJournalier: 300));
    final v = (await repo.lireParId(id))!;
    await repo.modifier(Vehicule(
        id: v.id,
        marque: v.marque,
        modele: v.modele,
        immatriculation: v.immatriculation,
        annee: v.annee,
        tarifJournalier: 350));
    expect((await repo.lireParId(id))!.tarifJournalier, 350);
  });
}