import 'package:material_ui/material_ui.dart';

import '../database/database_helper.dart';
import '../models/client.dart';
import '../models/deal.dart';
import '../models/vehicule.dart';
import '../services/deal_service.dart';
import '../services/paiement_service.dart';
import 'deal_screen.dart';

class DealScreenReel extends StatefulWidget {
  final Client client;
  final Vehicule vehicule;
  final DateTime debut;
  final DateTime fin;
  final int utilisateurId;
  final bool locationDirecte;
  final bool retournerDealEnregistre;
  final DealService? dealService;

  const DealScreenReel({
    super.key,
    required this.client,
    required this.vehicule,
    required this.debut,
    required this.fin,
    required this.utilisateurId,
    required this.locationDirecte,
    this.retournerDealEnregistre = false,
    this.dealService,
  });

  @override
  State<DealScreenReel> createState() => _DealScreenReelState();
}

class _DealScreenReelState extends State<DealScreenReel> {
  late final DealService _dealService;
  late final Deal _brouillon;

  @override
  void initState() {
    super.initState();

    _dealService = widget.dealService ?? DealService();

    _brouillon = _dealService.preparer(
      vehicule: widget.vehicule,
      client: widget.client,
      debut: widget.debut,
      fin: widget.fin,
      utilisateurId: widget.utilisateurId,
      locationDirecte: widget.locationDirecte,
    );
  }

  @override
  Widget build(BuildContext context) {
    return DealScreen(
      client: '${widget.client.nom} ${widget.client.prenom}',
      vehicule:
          '${widget.vehicule.marque} ${widget.vehicule.modele} (${widget.vehicule.immatriculation})',
      debut: widget.debut,
      fin: widget.fin,
      expirationPermis: widget.client.expirationPermis,
      montant: _brouillon.montantTotal,
      totalPaye: 0,
      estLocation: widget.locationDirecte,
      calculerAlertes: (totalPaye) {
        return _dealService.alertes(
          _brouillon,
          widget.client,
          totalPaye: totalPaye,
          pourLocation: widget.locationDirecte,
        );
      },
      onOfficialiser: (paiements) async {
        final deal = await _enregistrerDealAvecPaiements(
          dealService: _dealService,
          brouillon: _brouillon,
          client: widget.client,
          paiements: paiements,
        );

        if (widget.retournerDealEnregistre && context.mounted) {
          Navigator.of(context).pop<Deal>(deal);
        }

        return deal.id!;
      },
    );
  }
}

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

  var paiementAutorise = false;

  if (paiements.isNotEmpty) {
    final utilisateurs = await db.query(
      'utilisateur',
      columns: ['role', 'p2_paiements'],
      where: 'id = ? AND actif = 1',
      whereArgs: [brouillon.creePar],
      limit: 1,
    );

    if (utilisateurs.isEmpty) {
      throw StateError('Utilisateur inactif ou introuvable');
    }

    final utilisateur = utilisateurs.single;

    paiementAutorise =
        utilisateur['role'] == 'ADMIN' || utilisateur['p2_paiements'] == 1;

    if (!paiementAutorise) {
      throw StateError('Permission P2 requise');
    }
  }

  final paiementService = PaiementService(
    db,
    peutGererPaiements: (_) async => paiementAutorise,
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
