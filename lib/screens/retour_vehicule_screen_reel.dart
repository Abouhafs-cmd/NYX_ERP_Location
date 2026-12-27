import 'package:flutter/material.dart';
import 'package:nyx_erp_location/ui/nyx_layout.dart';

import '../database/database_helper.dart';
import '../models/deal.dart';
import '../models/enums.dart';
import '../models/utilisateur.dart';
import '../services/deal_service.dart';
import '../services/paiement_service.dart';
import 'retour_vehicule_screen.dart';

class RetourVehiculeScreenReel extends StatefulWidget {
  const RetourVehiculeScreenReel({
    super.key,
    required this.deal,
    required this.vehicule,
    required this.utilisateur,
  });

  final Deal deal;
  final String vehicule;
  final Utilisateur utilisateur;

  @override
  State<RetourVehiculeScreenReel> createState() =>
      _RetourVehiculeScreenReelState();
}

class _RetourVehiculeScreenReelState extends State<RetourVehiculeScreenReel> {
  Future<double>? _solde;

  @override
  void initState() {
    super.initState();
    _chargerSolde();
  }

  @override
  void didUpdateWidget(covariant RetourVehiculeScreenReel oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.deal.id != widget.deal.id ||
        oldWidget.deal.etat != widget.deal.etat ||
        oldWidget.utilisateur.id != widget.utilisateur.id ||
        oldWidget.utilisateur.actif != widget.utilisateur.actif) {
      _chargerSolde();
    }
  }

  void _chargerSolde() {
    final dealId = widget.deal.id;

    if (dealId == null ||
        widget.deal.etat != EtatDeal.enCours ||
        widget.utilisateur.id == null ||
        !widget.utilisateur.actif) {
      _solde = null;
      return;
    }

    _solde = lireSoldePourRetour(dealId);
  }

  @override
  Widget build(BuildContext context) {
    final dealId = widget.deal.id;
    final utilisateurId = widget.utilisateur.id;
    final solde = _solde;

    if (solde == null || dealId == null || utilisateurId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Retour du véhicule')),
        body: NyxBackdrop(
          child: const Center(
            child: Text('Sélectionnez un Deal en cours avec un compte actif.'),
          ),
        ),
      );
    }

    return FutureBuilder<double>(
      future: solde,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: NyxBackdrop(
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Retour du véhicule')),
            body: NyxBackdrop(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Impossible de lire le solde.'),
                    TextButton(
                      onPressed: () => setState(_chargerSolde),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return RetourVehiculeScreen(
          key: ValueKey(dealId),
          vehicule: widget.vehicule,
          finPrevue: widget.deal.dateFin,
          soldeActuel: snapshot.requireData,
          peutSaisirFrais:
              widget.utilisateur.estAdmin || widget.utilisateur.p1Montants,
          onEnregistrer: (retour) => enregistrerRetourReel(
            dealId: dealId,
            utilisateurId: utilisateurId,
            retour: retour,
          ),
        );
      },
    );
  }
}

Future<double> lireSoldePourRetour(int dealId) async {
  final db = await DatabaseHelper.instance.database;
  final paiements = PaiementService(db, peutGererPaiements: (_) async => false);

  return paiements.solde(dealId);
}

Future<void> enregistrerRetourReel({
  required int dealId,
  required int utilisateurId,
  required RetourSaisi retour,
}) {
  return DealService().enregistrerRetour(
    dealId,
    retour.kmRetour,
    utilisateurId: utilisateurId,
    dateRetour: retour.dateRetour,
    note: retour.note,
    fraisSupplementaires: retour.fraisSupplementaires,
  );
}
