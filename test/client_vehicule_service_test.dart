
import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/database/database_helper.dart';
import 'package:nyx_erp_location/database/client_repository.dart';
import 'package:nyx_erp_location/database/vehicule_repository.dart';
import 'package:nyx_erp_location/database/utilisateur_repository.dart';
import 'package:nyx_erp_location/database/deal_repository.dart';
import 'package:nyx_erp_location/models/client.dart';
import 'package:nyx_erp_location/models/vehicule.dart';
import 'package:nyx_erp_location/models/deal.dart';
import 'package:nyx_erp_location/models/enums.dart';
import 'package:nyx_erp_location/models/utilisateur.dart';
import 'package:nyx_erp_location/services/client_service.dart';
import 'package:nyx_erp_location/services/vehicule_service.dart';
import 'package:nyx_erp_location/services/exceptions.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late ClientService clientService;
  late VehiculeService vehiculeService;

  setUp(() async {
    db = await openDatabase(
      inMemoryDatabasePath,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
    );

    await DatabaseHelper.creerTables(db);
    DatabaseHelper.instance.utiliserBase(db);

    clientService = ClientService();
    vehiculeService = VehiculeService();
  });

  tearDown(() async => db.close());

  Client client({String cin = 'AB123456'}) => Client(
        nom: 'Alami',
        prenom: 'Sara',
        dateNaissance: DateTime(1998, 5, 1),
        cin: cin,
        telephone: '0612345678',
        numeroPermis: 'P123',
        expirationPermis: DateTime(2030, 1, 1),
      );

  Vehicule vehicule() => Vehicule(
        marque: 'Dacia',
        modele: 'Logan',
        immatriculation: '1234-A-5',
        annee: 2022,
        tarifJournalier: 300,
      );

  Future<int> creerAdmin() {
    return UtilisateurRepository().inserer(
      Utilisateur(
        nomUtilisateur: 'admin',
        motDePasseHash: 'hash',
        nomComplet: 'Admin',
        role: Role.admin,
      ),
    );
  }

  Future<void> creerReservation({
    required int vehiculeId,
    required int clientId,
    required int utilisateurId,
  }) async {
    await DealRepository().inserer(
      Deal(
        vehiculeId: vehiculeId,
        clientId: clientId,
        creePar: utilisateurId,
        dateCreation: DateTime(2026, 12, 20, 10),
        dateDebut: DateTime(2026, 12, 21, 10),
        dateFin: DateTime(2026, 12, 23, 10),
        dateFinInitiale: DateTime(2026, 12, 23, 10),
        tarifJournalier: 300,
        montantTotal: 600,
        etat: EtatDeal.reservee,
      ),
    );
  }

  test('créer un client', () async {
    final id = await clientService.creer(client());

    expect(id, greaterThan(0));

    final saved = await ClientRepository().lireParId(id);
    expect(saved, isNotNull);
    expect(saved!.cin, 'AB123456');
  });

  test('refuser un CIN déjà utilisé', () async {
    await clientService.creer(client());

    expect(
      () => clientService.creer(client()),
      throwsA(isA<CinExistantException>()),
    );
  });

  test('rechercher un client par nom, CIN ou téléphone', () async {
    await clientService.creer(client());

    expect((await clientService.rechercher('Alami')).length, 1);
    expect((await clientService.rechercher('AB123456')).length, 1);
    expect((await clientService.rechercher('0612345678')).length, 1);
    expect(await clientService.rechercher('inconnu'), isEmpty);
  });

  test('lister les véhicules', () async {
    await vehiculeService.creer(vehicule());

    final result = await vehiculeService.lister();

    expect(result.length, 1);
    expect(result.first.immatriculation, '1234-A-5');
  });

  test('créer un véhicule', () async {
    final id = await vehiculeService.creer(vehicule());

    expect(id, greaterThan(0));
    expect(await VehiculeRepository().lireParId(id), isNotNull);
  });

  test('marquer un véhicule comme indisponible', () async {
    final id = await vehiculeService.creer(vehicule());

    await vehiculeService.marquerIndisponible(id, true);

    expect(
      (await VehiculeRepository().lireParId(id))!.indisponible,
      isTrue,
    );
  });

  test('refuser indisponibilité pendant une location en cours', () async {
    final uId = await creerAdmin();
    final vId = await vehiculeService.creer(vehicule());
    final cId = await clientService.creer(client());

    await DealRepository().inserer(
      Deal(
        vehiculeId: vId,
        clientId: cId,
        creePar: uId,
        dateCreation: DateTime(2026, 12, 20, 10),
        dateDebut: DateTime(2026, 12, 20, 10),
        dateFin: DateTime(2026, 12, 22, 10),
        dateFinInitiale: DateTime(2026, 12, 22, 10),
        tarifJournalier: 300,
        montantTotal: 600,
        etat: EtatDeal.enCours,
      ),
    );

    expect(
      () => vehiculeService.marquerIndisponible(vId, true),
      throwsA(isA<TransitionInterditeException>()),
    );
  });

  test('avertir si le véhicule possède une réservation', () async {
    final uId = await creerAdmin();
    final vId = await vehiculeService.creer(vehicule());
    final cId = await clientService.creer(client());

    await creerReservation(
      vehiculeId: vId,
      clientId: cId,
      utilisateurId: uId,
    );

    final avertissement =
        await vehiculeService.marquerIndisponible(vId, true);

    expect(avertissement, isNotNull);
    expect(avertissement, contains('réservation'));

    final saved = await VehiculeRepository().lireParId(vId);
    expect(saved!.indisponible, isFalse);
  });

  test('autoriser indisponibilité après confirmation réservation', () async {
    final uId = await creerAdmin();
    final vId = await vehiculeService.creer(vehicule());
    final cId = await clientService.creer(client());

    await creerReservation(
      vehiculeId: vId,
      clientId: cId,
      utilisateurId: uId,
    );

    final resultat = await vehiculeService.marquerIndisponible(
      vId,
      true,
      confirmerReservation: true,
    );

    expect(resultat, isNull);

    final saved = await VehiculeRepository().lireParId(vId);
    expect(saved!.indisponible, isTrue);
  });
}
