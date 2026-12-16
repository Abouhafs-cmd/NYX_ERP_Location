import '../models/client.dart';
import '../models/deal.dart';
import '../models/enums.dart';
import '../models/vehicule.dart';
import 'disponibilite_service.dart';
import 'tarification_service.dart';
import '../database/database_helper.dart';
import 'exceptions.dart';

class DealService {
  final TarificationService _tarification;
  final DisponibiliteService _disponibilite;

  DealService({
    TarificationService? tarification,
    DisponibiliteService? disponibilite,
  })  : _tarification = tarification ?? TarificationService(),
        _disponibilite = disponibilite ?? DisponibiliteService();

  /// Construit un Deal (sans l'enregistrer) : le tarif est figé (RG-15)
  /// et le montant calculé (RG-14).
  /// [locationDirecte] : vrai = créé directement En cours (RG-08),
  /// faux = réservation.
  Deal preparer({
    required Vehicule vehicule,
    required Client client,
    required DateTime debut,
    required DateTime fin,
    required int utilisateurId,
    required bool locationDirecte,
  }) {
    if (!fin.isAfter(debut)) {
      throw ArgumentError('La date de fin doit être après la date de début.');
    }
    return Deal(
      vehiculeId: vehicule.id!,
      clientId: client.id!,
      creePar: utilisateurId,
      dateCreation: DateTime.now(),
      dateDebut: debut,
      dateFin: fin,
      dateFinInitiale: fin,
      tarifJournalier: vehicule.tarifJournalier,
      montantTotal: _tarification.calculerMontant(
          vehicule.tarifJournalier, debut, fin),
      etat: locationDirecte ? EtatDeal.enCours : EtatDeal.reservee,
    );
  }
    /// Alertes non bloquantes à afficher avant d'officialiser (RG-07, RG-10).
  /// [totalPaye] : somme des paiements déjà enregistrés pour ce Deal.
  List<String> alertes(Deal deal, Client client, {double totalPaye = 0}) {
    final messages = <String>[];

    // RG-07 : le permis expire avant la fin prévue
    if (client.expirationPermis.isBefore(deal.dateFin)) {
      messages.add('Le permis du client expire avant la fin de la location.');
    }

    // RG-10 : location sans paiement intégral
    if (deal.etat == EtatDeal.enCours &&
        totalPaye < deal.montantTotal + deal.fraisSupplementaires) {
      messages.add('Le paiement intégral n\'est pas encore enregistré.');
    }

    return messages;
  }
    /// Enregistre le Deal après avoir revérifié, dans la même transaction,
  /// que le véhicule est libre (RG-01). Renvoie le Deal avec son id.
  Future<Deal> officialiser(Deal deal) async {
    final db = await DatabaseHelper.instance.database;

    return db.transaction<Deal>((txn) async {
      final libre = await _disponibilite.estDisponible(
        deal.vehiculeId,
        deal.dateDebut,
        deal.dateFin,
        executor: txn,
      );
      if (!libre) {
        throw ChevauchementException(
            'Ce véhicule n\'est pas disponible sur cette période.');
      }

      final id = await txn.insert('deal', deal.toMap()..remove('id'));
      final lignes = await txn.query('deal', where: 'id = ?', whereArgs: [id]);
      return Deal.fromMap(lignes.first);
    });
  }
  
}
