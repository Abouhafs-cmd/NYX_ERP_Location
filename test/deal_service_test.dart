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
import 'package:nyx_erp_location/services/disponibilite_service.dart';
import 'package:nyx_erp_location/models/deal.dart';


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
    // ----- M3 : transitions, transformation, annulation -----

  Future<int> reserver(int debut, int fin) async =>
      (await service.officialiser(service.preparer(
              vehicule: vehicule, client: client,
              debut: d(debut), fin: d(fin),
              utilisateurId: uId, locationDirecte: false)))
          .id!;

  Future<EtatDeal> etatEnBase(int id) async =>
      (await DealRepository().lireParId(id))!.etat;

  Future<int> creerEmploye(String nom,
          {bool p4 = false, bool p1 = false}) =>
      UtilisateurRepository().inserer(Utilisateur(
          nomUtilisateur: nom,
          motDePasseHash: 'x',
          nomComplet: nom,
          role: Role.employe,
          p4AnnulerDeal: p4,
          p1Montants: p1));

  test('transitions : seules celles de RG-08 sont permises', () {
    service.verifierTransition(EtatDeal.reservee, EtatDeal.enCours);
    service.verifierTransition(EtatDeal.reservee, EtatDeal.annulee);
    service.verifierTransition(EtatDeal.enCours, EtatDeal.terminee);

    expect(() => service.verifierTransition(EtatDeal.terminee, EtatDeal.enCours),
        throwsA(isA<TransitionInterditeException>()));
    expect(() => service.verifierTransition(EtatDeal.annulee, EtatDeal.reservee),
        throwsA(isA<TransitionInterditeException>()));
    expect(() => service.verifierTransition(EtatDeal.enCours, EtatDeal.annulee),
        throwsA(isA<TransitionInterditeException>()));
    expect(() => service.verifierTransition(EtatDeal.reservee, EtatDeal.terminee),
        throwsA(isA<TransitionInterditeException>()));
  });

  test('transformer : Réservée devient En cours', () async {
    final id = await reserver(20, 22);
    await service.transformerEnLocation(id);
    expect(await etatEnBase(id), EtatDeal.enCours);
  });

  test('transformer deux fois est refusé', () async {
    final id = await reserver(20, 22);
    await service.transformerEnLocation(id);
    expect(() => service.transformerEnLocation(id),
        throwsA(isA<TransitionInterditeException>()));
  });

  test('annuler : l\'administrateur peut annuler une réservation', () async {
    final id = await reserver(20, 22);
    await service.annuler(id, uId);
    expect(await etatEnBase(id), EtatDeal.annulee);
  });

  test('annuler : un employé sans P4 est refusé', () async {
    final id = await reserver(20, 22);
    final emp = await creerEmploye('emp1', p4: false);
    expect(() => service.annuler(id, emp),
        throwsA(isA<PermissionRefuseeException>()));
    expect(await etatEnBase(id), EtatDeal.reservee);
  });

  test('annuler : un employé avec P4 peut annuler', () async {
    final id = await reserver(20, 22);
    final emp = await creerEmploye('emp2', p4: true);
    await service.annuler(id, emp);
    expect(await etatEnBase(id), EtatDeal.annulee);
  });

  test('annuler : une location En cours ne peut pas être annulée', () async {
    final id = await reserver(20, 22);
    await service.transformerEnLocation(id);
    expect(() => service.annuler(id, uId),
        throwsA(isA<TransitionInterditeException>()));
  });

  test('annuler libère le véhicule', () async {
    final id = await reserver(20, 22);
    final dispo = DisponibiliteService();
    expect(await dispo.estDisponible(vehicule.id!, d(20), d(22)), false);
    await service.annuler(id, uId);
    expect(await dispo.estDisponible(vehicule.id!, d(20), d(22)), true);
  });

  test('un Deal annulé ne peut plus être transformé', () async {
    final id = await reserver(20, 22);
    await service.annuler(id, uId);
    expect(() => service.transformerEnLocation(id),
        throwsA(isA<TransitionInterditeException>()));
  });
    // ----- M5 : retour du véhicule -----

  /// Crée une réservation, la transforme en location et renvoie son id.
  Future<int> louer(int debut, int fin) async {
    final id = await reserver(debut, fin);
    await service.transformerEnLocation(id);
    return id;
  }

  test('retour : le Deal passe à Terminée avec ses informations', () async {
    final id = await louer(20, 22);
    await service.enregistrerRetour(id, 12000,
        utilisateurId: uId, dateRetour: d(22, 9), note: 'RAS');

    final deal = (await DealRepository().lireParId(id))!;
    expect(deal.etat, EtatDeal.terminee);
    expect(deal.kmRetour, 12000);
    expect(deal.noteRetour, 'RAS');
    expect(deal.dateRetourReelle, d(22, 9));
    expect(deal.retourPar, uId);
  });

  test('retour : le kilométrage du véhicule est mis à jour', () async {
    final id = await louer(20, 22);
    await service.enregistrerRetour(id, 15000, utilisateurId: uId);
    final v = (await VehiculeRepository().lireParId(vehicule.id!))!;
    expect(v.kilometrage, 15000);
  });

  test('retour : le véhicule redevient disponible', () async {
    final id = await louer(20, 22);
    final dispo = DisponibiliteService();
    expect(await dispo.estDisponible(vehicule.id!, d(21), d(23)), false);
    await service.enregistrerRetour(id, 100, utilisateurId: uId);
    expect(await dispo.estDisponible(vehicule.id!, d(21), d(23)), true);
  });

  test('retour : une réservation ne peut pas être rendue', () async {
    final id = await reserver(20, 22);
    expect(() => service.enregistrerRetour(id, 100, utilisateurId: uId),
        throwsA(isA<TransitionInterditeException>()));
    expect(await etatEnBase(id), EtatDeal.reservee);
  });

  test('retour : un Deal déjà terminé ne peut pas être rendu deux fois',
      () async {
    final id = await louer(20, 22);
    await service.enregistrerRetour(id, 100, utilisateurId: uId);
    expect(() => service.enregistrerRetour(id, 200, utilisateurId: uId),
        throwsA(isA<TransitionInterditeException>()));
  });

  test('retour : les frais sont ignorés sans P1', () async {
    final id = await louer(20, 22);
    final emp = await creerEmploye('sansP1');
    await service.enregistrerRetour(id, 100,
        utilisateurId: emp, fraisSupplementaires: 150);
    expect((await DealRepository().lireParId(id))!.fraisSupplementaires, 0);
  });

  test('retour : les frais sont enregistrés avec P1', () async {
    final id = await louer(20, 22);
    final emp = await creerEmploye('avecP1', p1: true);
    await service.enregistrerRetour(id, 100,
        utilisateurId: emp, fraisSupplementaires: 150);
    expect((await DealRepository().lireParId(id))!.fraisSupplementaires, 150);
  });

  test('retour : un kilométrage négatif est refusé', () async {
    final id = await louer(20, 22);
    expect(() => service.enregistrerRetour(id, -5, utilisateurId: uId),
        throwsArgumentError);
    expect(await etatEnBase(id), EtatDeal.enCours);
  });
    // ----- M4 : modifier les dates et corriger le montant -----

  Future<Deal> dealEnBase(int id) async =>
      (await DealRepository().lireParId(id))!;

  test('modifier : prolonger une réservation recalcule le montant', () async {
    final id = await reserver(20, 22);
    final deal = await service.modifierDates(id, d(20), d(24));
    expect(deal.dateFin, d(24));
    expect(deal.montantTotal, 1200); // 4 jours × 300
    expect(deal.dateFinInitiale, d(22)); // la fin d'origine est conservée
  });

  test('modifier : prolonger une location en cours', () async {
    final id = await louer(20, 22);
    final deal = await service.modifierDates(id, d(20), d(23));
    expect(deal.montantTotal, 900);
    expect(deal.etat, EtatDeal.enCours);
  });

  test('modifier : le tarif figé du Deal est utilisé (RG-15)', () async {
    final id = await reserver(20, 22);
    await db.update('vehicule', {'tarif_journalier': 500},
        where: 'id = ?', whereArgs: [vehicule.id]);
    final deal = await service.modifierDates(id, d(20), d(23));
    expect(deal.montantTotal, 900); // 3 × 300, pas 3 × 500
  });

  test('modifier : un chevauchement est refusé', () async {
    await reserver(20, 22);
    final b = await reserver(23, 25);
    expect(() => service.modifierDates(b, d(21), d(25)),
        throwsA(isA<ChevauchementException>()));
    expect((await dealEnBase(b)).dateDebut, d(23)); // inchangé
  });

  test('modifier : prolonger une location se heurte à la réservation suivante',
      () async {
    final a = await louer(20, 22);
    await reserver(22, 24);
    expect(() => service.modifierDates(a, d(20), d(23)),
        throwsA(isA<ChevauchementException>()));
  });

  test('modifier : le début d\'une location en cours ne peut pas changer',
      () async {
    final id = await louer(20, 22);
    expect(() => service.modifierDates(id, d(21), d(23)),
        throwsA(isA<TransitionInterditeException>()));
  });

  test('modifier : un Deal terminé ne peut plus être modifié', () async {
    final id = await louer(20, 22);
    await service.enregistrerRetour(id, 100, utilisateurId: uId);
    expect(() => service.modifierDates(id, d(20), d(24)),
        throwsA(isA<TransitionInterditeException>()));
  });

  test('modifier : fin avant début refusée', () async {
    final id = await reserver(20, 22);
    expect(() => service.modifierDates(id, d(22), d(20)), throwsArgumentError);
  });

  test('modifier : le recalcul remplace une correction manuelle', () async {
    final id = await reserver(20, 22);
    await service.corrigerMontant(id, 999, utilisateurId: uId);
    final deal = await service.modifierDates(id, d(20), d(23));
    expect(deal.montantTotal, 900);
    expect(deal.montantModifie, false);
    expect(deal.montantModifiePar, isNull);
  });

  test('corriger : un employé avec P1 modifie le montant et reste identifiable',
      () async {
    final id = await reserver(20, 22);
    final emp = await creerEmploye('p1', p1: true);
    await service.corrigerMontant(id, 450, utilisateurId: emp);
    final deal = await dealEnBase(id);
    expect(deal.montantTotal, 450);
    expect(deal.montantModifie, true);
    expect(deal.montantModifiePar, emp);
    expect(deal.montantModifieLe, isNotNull);
  });

  test('corriger : un employé sans P1 est refusé', () async {
    final id = await reserver(20, 22);
    final emp = await creerEmploye('sansP1');
    expect(() => service.corrigerMontant(id, 450, utilisateurId: emp),
        throwsA(isA<PermissionRefuseeException>()));
    expect((await dealEnBase(id)).montantTotal, 600); // inchangé
  });

  test('corriger : l\'administrateur peut corriger', () async {
    final id = await reserver(20, 22);
    await service.corrigerMontant(id, 500, utilisateurId: uId);
    expect((await dealEnBase(id)).montantTotal, 500);
  });

  test('corriger : un Deal terminé ne peut plus être corrigé', () async {
    final id = await louer(20, 22);
    await service.enregistrerRetour(id, 100, utilisateurId: uId);
    expect(() => service.corrigerMontant(id, 500, utilisateurId: uId),
        throwsA(isA<TransitionInterditeException>()));
  });

  test('corriger : un montant négatif est refusé', () async {
    final id = await reserver(20, 22);
    expect(() => service.corrigerMontant(id, -10, utilisateurId: uId),
        throwsArgumentError);
  });
}
