import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/database/client_repository.dart';
import 'package:nyx_erp_location/database/database_helper.dart';
import 'package:nyx_erp_location/database/deal_repository.dart';
import 'package:nyx_erp_location/database/utilisateur_repository.dart';
import 'package:nyx_erp_location/database/vehicule_repository.dart';
import 'package:nyx_erp_location/models/client.dart';
import 'package:nyx_erp_location/models/deal.dart';
import 'package:nyx_erp_location/models/enums.dart';
import 'package:nyx_erp_location/models/utilisateur.dart';
import 'package:nyx_erp_location/models/vehicule.dart';
import 'package:nyx_erp_location/services/disponibilite_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late int uId, vId, cId;
  final service = DisponibiliteService();

  // Raccourci : date en décembre 2026
  DateTime d(int jour, [int heure = 10]) => DateTime(2026, 12, jour, heure);

  // Crée un Deal sur le véhicule de test
  Future<int> creerDeal(DateTime debut, DateTime fin,
      {EtatDeal etat = EtatDeal.reservee}) {
    return DealRepository().inserer(Deal(
      vehiculeId: vId, clientId: cId, creePar: uId,
      dateCreation: d(14), dateDebut: debut, dateFin: fin,
      dateFinInitiale: fin, tarifJournalier: 300, montantTotal: 600,
      etat: etat,
    ));
  }

  setUp(() async {
    db = await openDatabase(
      inMemoryDatabasePath,
      onConfigure: (x) => x.execute('PRAGMA foreign_keys = ON'),
    );
    await DatabaseHelper.creerTables(db);
    DatabaseHelper.instance.utiliserBase(db);

    uId = await UtilisateurRepository().inserer(Utilisateur(
        nomUtilisateur: 'admin', motDePasseHash: 'x',
        nomComplet: 'Admin', role: Role.admin));
    vId = await VehiculeRepository().inserer(Vehicule(
        marque: 'Dacia', modele: 'Logan', immatriculation: '1-A-1',
        annee: 2022, tarifJournalier: 300));
    cId = await ClientRepository().inserer(Client(
        nom: 'Alami', prenom: 'Sara', dateNaissance: DateTime(1998),
        cin: 'AB1', telephone: '0600000000', numeroPermis: 'P1',
        expirationPermis: DateTime(2030)));
  });

  tearDown(() async => db.close());

  test('véhicule sans Deal : disponible', () async {
    expect(await service.estDisponible(vId, d(20), d(22)), true);
  });

  test('période qui chevauche un Deal : indisponible', () async {
    await creerDeal(d(20), d(22));
    expect(await service.estDisponible(vId, d(21), d(23)), false);
  });

  test('période qui commence à l\'heure de fin du Deal : disponible', () async {
    await creerDeal(d(20), d(22));
    expect(await service.estDisponible(vId, d(22), d(24)), true);
  });

  test('un Deal annulé libère le véhicule', () async {
    await creerDeal(d(20), d(22), etat: EtatDeal.annulee);
    expect(await service.estDisponible(vId, d(20), d(22)), true);
  });

  test('véhicule marqué indisponible à la main : indisponible', () async {
    await db.update('vehicule', {'indisponible': 1},
        where: 'id = ?', whereArgs: [vId]);
    expect(await service.estDisponible(vId, d(20), d(22)), false);
  });

  test('ignorerDealId : le Deal ne se bloque pas lui-même', () async {
    final dealId = await creerDeal(d(20), d(22));
    expect(
        await service.estDisponible(vId, d(20), d(24), ignorerDealId: dealId),
        true);
  });

  test('véhicule inexistant : indisponible', () async {
    expect(await service.estDisponible(999, d(20), d(22)), false);
  });
    // ----- vehiculesPourPeriode -----

  Future<StatutVehicule> statutDe(int id, DateTime debut, DateTime fin) async {
    final liste = await service.vehiculesPourPeriode(debut, fin);
    return liste.firstWhere((x) => x.vehicule.id == id).statut;
  }

  test('statut : véhicule sans Deal = disponible', () async {
    expect(await statutDe(vId, d(20), d(22)), StatutVehicule.disponible);
  });

  test('statut : Deal réservé = réservé', () async {
    await creerDeal(d(20), d(22));
    expect(await statutDe(vId, d(20), d(22)), StatutVehicule.reserve);
  });

  test('statut : Deal en cours = loué', () async {
    await creerDeal(d(20), d(22), etat: EtatDeal.enCours);
    expect(await statutDe(vId, d(21), d(23)), StatutVehicule.loue);
  });

  test('statut : indisponible à la main passe avant le reste', () async {
    await creerDeal(d(20), d(22), etat: EtatDeal.enCours);
    await db.update('vehicule', {'indisponible': 1},
        where: 'id = ?', whereArgs: [vId]);
    expect(await statutDe(vId, d(20), d(22)), StatutVehicule.indisponible);
  });

  test('statut : un Deal hors de la période ne compte pas', () async {
    await creerDeal(d(20), d(22), etat: EtatDeal.enCours);
    expect(await statutDe(vId, d(25), d(27)), StatutVehicule.disponible);
  });

  test('un véhicule archivé n\'est pas listé', () async {
    final archiveId = await VehiculeRepository().inserer(Vehicule(
        marque: 'Fiat', modele: 'Panda', immatriculation: '2-B-2',
        annee: 2018, tarifJournalier: 200, archive: true));
    final liste = await service.vehiculesPourPeriode(d(20), d(22));
    expect(liste.any((x) => x.vehicule.id == archiveId), false);
    expect(liste.length, 1); // seulement le véhicule de test
  });
}
