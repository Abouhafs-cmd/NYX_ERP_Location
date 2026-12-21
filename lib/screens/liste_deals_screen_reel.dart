import 'package:flutter/material.dart';
import 'package:nyx_erp_location/ui/nyx_layout.dart';

import '../database/database_helper.dart';
import '../models/deal.dart';
import '../models/utilisateur.dart';
import '../services/deal_service.dart';
import 'historique_paiements_screen.dart';
import 'liste_deals_screen.dart';
import 'retour_vehicule_screen_reel.dart';

Future<List<LigneDeal>> chargerListeDeals() async {
  final db = await DatabaseHelper.instance.database;
  final lignes = await db.rawQuery('''
    SELECT d.*,
           c.prenom AS client_prenom,
           c.nom AS client_nom,
           c.expiration_permis AS client_expiration_permis,
           v.marque AS vehicule_marque,
           v.modele AS vehicule_modele,
           v.immatriculation AS vehicule_immatriculation
    FROM deal AS d
    INNER JOIN client AS c ON c.id = d.client_id
    INNER JOIN vehicule AS v ON v.id = d.vehicule_id
    ORDER BY d.date_debut DESC, d.id DESC
  ''');

  return [
    for (final ligne in lignes)
      LigneDeal(
        deal: Deal.fromMap(ligne),
        expirationPermis: DateTime.parse(
          ligne['client_expiration_permis'] as String,
        ),
        client: '${ligne['client_prenom']} ${ligne['client_nom']}',
        vehicule:
            '${ligne['vehicule_marque']} ${ligne['vehicule_modele']}'
            ' · ${ligne['vehicule_immatriculation']}',
      ),
  ];
}

class ListeDealsScreenReel extends StatelessWidget {
  const ListeDealsScreenReel({super.key, required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  Widget build(BuildContext context) {
    final utilisateurId = utilisateur.id;

    if (utilisateurId == null || !utilisateur.actif) {
      return Scaffold(
        appBar: AppBar(title: const Text('Liste des Deals')),
        body: NyxBackdrop(
          child: const Center(child: Text('Un compte actif est requis.')),
        ),
      );
    }

    final peutAnnuler = utilisateur.estAdmin || utilisateur.p4AnnulerDeal;
    final peutCorrigerMontant = utilisateur.estAdmin || utilisateur.p1Montants;

    return ListeDealsScreen(
      charger: chargerListeDeals,
      onPaiements: (context, ligne) => Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => HistoriquePaiementsScreen(
            dealId: ligne.deal.id!,
            client: ligne.client,
            vehicule: ligne.vehicule,
            utilisateurId: utilisateurId,
          ),
        ),
      ),
      onRetour: (context, ligne) => Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => RetourVehiculeScreenReel(
            deal: ligne.deal,
            vehicule: ligne.vehicule,
            utilisateur: utilisateur,
          ),
        ),
      ),
      onModifierDates: (ligne, periode, {required bool permisIgnore}) =>
          DealService().modifierDates(
            ligne.deal.id!,
            periode.start,
            periode.end,
            permisIgnore: permisIgnore,
          ),
      onCorrigerMontant: peutCorrigerMontant
          ? (ligne, montant) => DealService().corrigerMontant(
              ligne.deal.id!,
              montant,
              utilisateurId: utilisateurId,
            )
          : null,
      onAnnuler: peutAnnuler
          ? (ligne) => DealService().annuler(ligne.deal.id!, utilisateurId)
          : null,
    );
  }
}
