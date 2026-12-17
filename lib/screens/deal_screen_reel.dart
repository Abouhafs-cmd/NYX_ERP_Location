import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/client.dart';
import '../models/deal.dart';
import '../models/vehicule.dart';
import '../services/deal_service.dart';
import '../services/paiement_service.dart';
import 'deal_screen.dart';

class DealScreenReel extends StatelessWidget {
  const DealScreenReel({
    super.key,
    required this.client,
    required this.vehicule,
    required this.debut,
    required this.fin,
    required this.utilisateurId,
    required this.locationDirecte,
    this.retournerDealEnregistre = false,
  });

  final Client client;
  final Vehicule vehicule;
  final DateTime debut;
  final DateTime fin;
  final int utilisateurId;
  final bool locationDirecte;

  /// Renvoie le Deal enregistré à la page appelante.
  final bool retournerDealEnregistre;

  @override
  Widget build(BuildContext context) {
    final dealService = DealService();
    final brouillon = dealService.preparer(
      vehicule: vehicule,
      client: client,
      debut: debut,
      fin: fin,
      utilisateurId: utilisateurId,
      locationDirecte: locationDirecte,
    );

    return DealScreen(
      client: '${client.prenom} ${client.nom}',
      vehicule: '${vehicule.marque} ${vehicule.modele}',
      debut: debut,
      fin: fin,
      expirationPermis: client.expirationPermis,
      montant: brouillon.montantTotal,
      totalPaye: 0,
      estLocation: locationDirecte,
      calculerAlertes: (totalPaye) =>
          dealService.alertes(brouillon, client, totalPaye: totalPaye),
      onOfficialiser: (paiements) async {
        final deal = await _enregistrerDealAvecPaiements(
          dealService: dealService,
          brouillon: brouillon,
          client: client,
          paiements: paiements,
        );

        if (retournerDealEnregistre &&
            context.mounted &&
            ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop<Deal>(deal);
        }

        return deal.id!;
      },
    );
  }
}

/// Appelé après la confirmation de l'employé.
Future<int> enregistrerDealEtPaiements({
  required DealService dealService,
  required Deal brouillon,
  required Client client,
  required List<PaiementBrouillon> paiements,
}) async {
  final deal = await _enregistrerDealAvecPaiements(
    dealService: dealService,
    brouillon: brouillon,
    client: client,
    paiements: paiements,
  );
  return deal.id!;
}

Future<Deal> _enregistrerDealAvecPaiements({
  required DealService dealService,
  required Deal brouillon,
  required Client client,
  required List<PaiementBrouillon> paiements,
}) async {
  final db = await DatabaseHelper.instance.database;
  final paiementService = PaiementService(
    db,
    peutGererPaiements: (utilisateurId) async {
      final utilisateurs = await db.query(
        'utilisateur',
        columns: ['role', 'p2_paiements'],
        where: 'id = ? AND actif = 1',
        whereArgs: [utilisateurId],
        limit: 1,
      );
      if (utilisateurs.isEmpty) return false;

      final utilisateur = utilisateurs.single;
      return utilisateur['role'] == 'ADMIN' || utilisateur['p2_paiements'] == 1;
    },
  );
  final permisIgnore = client.expirationPermis.isBefore(brouillon.dateFin);

  return dealService.officialiser(
    brouillon,
    enregistrerPaiements: (txn, dealId) async {
      if (permisIgnore) {
        await txn.update(
          'deal',
          {'permis_ignore': 1},
          where: 'id = ?',
          whereArgs: [dealId],
        );
      }

      for (final paiement in paiements) {
        await paiementService.enregistrer(
          dealId,
          paiement.montant,
          paiement.mode,
          brouillon.creePar,
          transaction: txn,
        );
      }
    },
  );
}
