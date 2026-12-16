import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/database/client_repository.dart';
import 'package:nyx_erp_location/database/database_helper.dart';
import 'package:nyx_erp_location/database/deal_repository.dart';
import 'package:nyx_erp_location/database/utilisateur_repository.dart';
import 'package:nyx_erp_location/database/vehicule_repository.dart';
import 'package:nyx_erp_location/models/client.dart';
import 'package:nyx_erp_location/models/enums.dart';
import 'package:nyx_erp_location/models/utilisateur.dart';
import 'package:nyx_erp_location/models/vehicule.dart';
import 'package:nyx_erp_location/services/deal_service.dart';
import 'package:nyx_erp_location/services/exceptions.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late int uId;
  late Vehicule vehicule;
  late Client client;
  final service = DealService();

  DateTime d(int jour, [int heure = 10]) => DateTime(2026, 12, jour, heure);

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
    final vId = await VehiculeRepository().inserer(Vehicule(
        marque: 'Dacia', modele: 'Logan', immatriculation: '1-A-1',
        annee: 2022, tarifJournalier: 300));
    final cId = await ClientRepository().inserer(Client(
        nom: 'Alami', prenom: 'Sara', dateNaissance: DateTime(1998),
        cin: 'AB1', telephone: '0600000000', numeroPermis: 'P1',
        expirationPermis: DateTime(2030)));
    vehicule = (await VehiculeRepository().lireParId(vId))!;
    client = (await ClientRepository().lireParId(cId))!;
  });

  tearDown(() async => db.close());

  // ----- preparer -----

  test('preparer : tarif figé, montant calculé, état Réservée', () {
    final deal = service.preparer(
        vehicule: vehicule, client: client, debut: d(20), fin: d(22),
        utilisateurId: uId, locationDirecte: false);
    expect(deal.tarifJournalier, 300);
    expect(deal.montantTotal, 600); // 2 jours × 300
    expect(deal.etat, EtatDeal.reservee);
    expect(deal.dateFinInitiale, d(22));
  });

  test('preparer : location directe = état En cours', () {
    final deal = service.preparer(
        vehicule: vehicule, client: client, debut: d(20), fin: d(21),
        utilisateurId: uId, locationDirecte: true);
    expect(deal.etat, EtatDeal.enCours);
  });

  test('preparer : fin avant début refusé', () {
    expect(
      () => service.preparer(
          vehicule: vehicule, client: client, debut: d(22), fin: d(20),
          utilisateurId: uId, locationDirecte: false),
      throwsArgumentError,
    );
  });

  // ----- alertes -----

  test('alerte : permis expirant avant la fin', () {
    final clientPermisCourt = Client(
        nom: 'A', prenom: 'B', dateNaissance: DateTime(1990), cin: 'X',
        telephone: '0600000000', numeroPermis: 'P',
        expirationPermis: d(21));
    final deal = service.preparer(
        vehicule: vehicule, client: client, debut: d(20), fin: d(23),
        utilisateurId: uId, locationDirecte: false);
    expect(service.alertes(deal, clientPermisCourt).length, 1);
    expect(service.alertes(deal, client), isEmpty);
  });

  test('alerte : location sans paiement intégral', () {
    final deal = service.preparer(
        vehicule: vehicule, client: client, debut: d(20), fin: d(22),
        utilisateurId: uId, locationDirecte: true);
    expect(service.alertes(deal, client).length, 1);
    expect(service.alertes(deal, client, totalPaye: 600), isEmpty);
  });

  // ----- officialiser -----

  test('officialiser : enregistre le Deal et renvoie son id', () async {
    final deal = service.preparer(
        vehicule: vehicule, client: client, debut: d(20), fin: d(22),
        utilisateurId: uId, locationDirecte: false);
    final enregistre = await service.officialiser(deal);
    expect(enregistre.id, isNotNull);
    expect((await DealRepository().lireTous()).length, 1);
  });

  test('officialiser : un chevauchement est refusé (RG-01)', () async {
    Future<void> creer(int debut, int fin) async => service.officialiser(
        service.preparer(
            vehicule: vehicule, client: client, debut: d(debut), fin: d(fin),
            utilisateurId: uId, locationDirecte: false));

    await creer(20, 22);
    expect(() => creer(21, 23), throwsA(isA<ChevauchementException>()));
    expect((await DealRepository().lireTous()).length, 1);
  });

  test('officialiser : le tarif du Deal reste figé (RG-15)', () async {
    final enregistre = await service.officialiser(service.preparer(
        vehicule: vehicule, client: client, debut: d(20), fin: d(22),
        utilisateurId: uId, locationDirecte: false));

    await db.update('vehicule', {'tarif_journalier': 500},
        where: 'id = ?', whereArgs: [vehicule.id]);

    final relu = await DealRepository().lireParId(enregistre.id!);
    expect(relu!.tarifJournalier, 300);
    expect(relu.montantTotal, 600);
  });
}
