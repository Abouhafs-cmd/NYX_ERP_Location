import '../models/client.dart';
import '../models/deal.dart';
import '../models/enums.dart';
import '../models/vehicule.dart';
import 'disponibilite_service.dart';
import 'tarification_service.dart';
import '../database/database_helper.dart';
import 'exceptions.dart';

import 'package:sqflite/sqflite.dart';

import '../models/utilisateur.dart';
import '../models/outils_db.dart';

class DealService {
  final TarificationService _tarification;
  final DisponibiliteService _disponibilite;

  DealService({
    TarificationService? tarification,
    DisponibiliteService? disponibilite,
  }) : _tarification = tarification ?? TarificationService(),
       _disponibilite = disponibilite ?? DisponibiliteService();

  /// Construit un Deal sans l'enregistrer.
  /// Le tarif est figé (RG-15) et le montant calculé (RG-14).
  /// [locationDirecte] détermine l'état initial du Deal (RG-08).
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
        vehicule.tarifJournalier,
        debut,
        fin,
      ),
      etat: locationDirecte ? EtatDeal.enCours : EtatDeal.reservee,
    );
  }

  /// Renvoie les alertes non bloquantes (RG-07, RG-10).
  /// [pourLocation] permet de vérifier une réservation avant sa transformation.
  List<String> alertes(
    Deal deal,
    Client client, {
    double totalPaye = 0,
    bool pourLocation = false,
  }) {
    final messages = <String>[];

    if (client.expirationPermis.isBefore(deal.dateFin)) {
      messages.add('Le permis du client expire avant la fin de la location.');
    }

    if ((deal.etat == EtatDeal.enCours || pourLocation) &&
        totalPaye < deal.montantTotal + deal.fraisSupplementaires) {
      messages.add('Le paiement intégral n\'est pas encore enregistré.');
    }

    return messages;
  }

  /// Vérifie la disponibilité et enregistre le Deal dans une transaction.
  /// [enregistrerPaiements] reçoit cette transaction et l'id du Deal.
  Future<Deal> officialiser(
    Deal deal, {
    Future<void> Function(Transaction txn, int dealId)? enregistrerPaiements,
  }) async {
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
          'Ce véhicule n\'est pas disponible sur cette période.',
        );
      }

      final id = await txn.insert('deal', deal.toMap()..remove('id'));

      if (enregistrerPaiements != null) {
        await enregistrerPaiements(txn, id);
      }

      final lignes = await txn.query('deal', where: 'id = ?', whereArgs: [id]);
      return Deal.fromMap(lignes.first);
    });
  }

  /// Transitions autorisées (RG-08). Terminée et Annulée sont finales.
  static const Map<EtatDeal, Set<EtatDeal>> _transitionsAutorisees = {
    EtatDeal.reservee: {EtatDeal.enCours, EtatDeal.annulee},
    EtatDeal.enCours: {EtatDeal.terminee},
  };

  static String _libelle(EtatDeal e) {
    switch (e) {
      case EtatDeal.reservee:
        return 'Réservée';
      case EtatDeal.enCours:
        return 'En cours';
      case EtatDeal.terminee:
        return 'Terminée';
      case EtatDeal.annulee:
        return 'Annulée';
    }
  }

  void verifierTransition(EtatDeal de, EtatDeal vers) {
    final permis = _transitionsAutorisees[de] ?? const <EtatDeal>{};

    if (!permis.contains(vers)) {
      throw TransitionInterditeException(
        'Impossible de passer de « ${_libelle(de)} » à « ${_libelle(vers)} ».',
      );
    }
  }

  Future<EtatDeal> _etatActuel(DatabaseExecutor txn, int dealId) async {
    final lignes = await txn.query(
      'deal',
      columns: ['etat'],
      where: 'id = ?',
      whereArgs: [dealId],
    );

    if (lignes.isEmpty) {
      throw ArgumentError('Deal introuvable : $dealId');
    }

    return etatDepuisDb(lignes.first['etat'] as String);
  }

  /// Réservée -> En cours : le client récupère le véhicule.
  Future<void> transformerEnLocation(int dealId) async {
    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      final etat = await _etatActuel(txn, dealId);
      verifierTransition(etat, EtatDeal.enCours);

      await txn.update(
        'deal',
        {'etat': etatVersDb(EtatDeal.enCours)},
        where: 'id = ?',
        whereArgs: [dealId],
      );
    });
  }

  /// Réservée -> Annulée, avec la permission P4 (RG-11).
  Future<void> annuler(int dealId, int utilisateurId) async {
    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      final lignes = await txn.query(
        'utilisateur',
        where: 'id = ?',
        whereArgs: [utilisateurId],
      );

      if (lignes.isEmpty) {
        throw PermissionRefuseeException();
      }

      final user = Utilisateur.fromMap(lignes.first);
      if (!user.actif || !(user.estAdmin || user.p4AnnulerDeal)) {
        throw PermissionRefuseeException(
          'Seul un employé disposant de la permission d\'annulation '
          'peut annuler une réservation.',
        );
      }

      final etat = await _etatActuel(txn, dealId);
      verifierTransition(etat, EtatDeal.annulee);

      await txn.update(
        'deal',
        {'etat': etatVersDb(EtatDeal.annulee)},
        where: 'id = ?',
        whereArgs: [dealId],
      );
    });
  }

  /// Enregistre le retour d'un Deal En cours (RG-21).
  /// Sans la permission P1, les frais supplémentaires restent à 0.
  Future<void> enregistrerRetour(
    int dealId,
    int kmRetour, {
    required int utilisateurId,
    DateTime? dateRetour,
    String? note,
    double fraisSupplementaires = 0,
  }) async {
    if (kmRetour < 0) {
      throw ArgumentError('Le kilométrage ne peut pas être négatif.');
    }

    if (fraisSupplementaires < 0) {
      throw ArgumentError(
        'Les frais supplémentaires ne peuvent pas être négatifs.',
      );
    }

    final db = await DatabaseHelper.instance.database;

    await db.transaction((txn) async {
      final lignes = await txn.query(
        'deal',
        where: 'id = ?',
        whereArgs: [dealId],
      );

      if (lignes.isEmpty) {
        throw ArgumentError('Deal introuvable : $dealId');
      }

      final deal = Deal.fromMap(lignes.first);
      verifierTransition(deal.etat, EtatDeal.terminee);

      final users = await txn.query(
        'utilisateur',
        where: 'id = ?',
        whereArgs: [utilisateurId],
      );

      if (users.isEmpty) {
        throw PermissionRefuseeException();
      }

      final user = Utilisateur.fromMap(users.first);
      if (!user.actif) {
        throw PermissionRefuseeException();
      }

      final peutSaisirFrais = user.estAdmin || user.p1Montants;
      final frais = peutSaisirFrais ? fraisSupplementaires : 0.0;

      await txn.update(
        'deal',
        {
          'etat': etatVersDb(EtatDeal.terminee),
          'date_retour_reelle': dateVersDb(dateRetour ?? DateTime.now()),
          'km_retour': kmRetour,
          'note_retour': note,
          'frais_supplementaires': frais,
          'retour_par': utilisateurId,
        },
        where: 'id = ?',
        whereArgs: [dealId],
      );

      await txn.update(
        'vehicule',
        {'kilometrage': kmRetour},
        where: 'id = ?',
        whereArgs: [deal.vehiculeId],
      );
    });
  }
}
