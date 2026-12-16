import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/deal.dart';
import '../models/enums.dart';
import '../models/outils_db.dart';
import '../services/exceptions.dart';
import 'retour_vehicule_screen.dart';

class LigneDeal {
  const LigneDeal({
    required this.deal,
    required this.client,
    required this.vehicule,
  });

  final Deal deal;
  final String client;
  final String vehicule;
}

void main() {
  final maintenant = DateTime.now();
  final lignes = [
    _ligneDemo(
      1,
      'Sara Démo',
      'Dacia Sandero',
      EtatDeal.reservee,
      maintenant.add(const Duration(days: 1)),
      maintenant.add(const Duration(days: 3)),
    ),
    _ligneDemo(
      2,
      'Yassine Démo',
      'Dacia Logan',
      EtatDeal.enCours,
      maintenant.subtract(const Duration(days: 2)),
      maintenant.subtract(const Duration(hours: 2)),
    ),
    _ligneDemo(
      3,
      'Imane Démo',
      'Renault Clio',
      EtatDeal.terminee,
      maintenant.subtract(const Duration(days: 5)),
      maintenant.subtract(const Duration(days: 3)),
    ),
    _ligneDemo(
      4,
      'Khalid Démo',
      'Hyundai i10',
      EtatDeal.annulee,
      maintenant.subtract(const Duration(days: 4)),
      maintenant.subtract(const Duration(days: 2)),
    ),
  ];

  void changerEtat(LigneDeal ligne, EtatDeal etat, {RetourSaisi? retour}) {
    final index = lignes.indexWhere(
      (element) => element.deal.id == ligne.deal.id,
    );
    if (index == -1) return;
    lignes[index] = LigneDeal(
      client: ligne.client,
      vehicule: ligne.vehicule,
      deal: Deal.fromMap({
        ...ligne.deal.toMap(),
        'id': ligne.deal.id,
        'etat': etatVersDb(etat),
        if (retour != null) ...{
          'date_retour_reelle': dateVersDb(retour.dateRetour),
          'km_retour': retour.kmRetour,
          'note_retour': retour.note,
          'frais_supplementaires': retour.fraisSupplementaires,
          'retour_par': 1,
        },
      }),
    );
  }

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ListeDealsScreen(
        charger: () async => List<LigneDeal>.of(lignes),
        onRetour: (context, ligne) async {
          var enregistre = false;
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => RetourVehiculeScreen(
                vehicule: ligne.vehicule,
                finPrevue: ligne.deal.dateFin,
                soldeActuel: 400,
                peutSaisirFrais: true,
                simulation: true,
                onEnregistrer: (retour) async {
                  changerEtat(ligne, EtatDeal.terminee, retour: retour);
                  enregistre = true;
                },
              ),
            ),
          );
          return enregistre;
        },
        onAnnuler: (ligne) async {
          changerEtat(ligne, EtatDeal.annulee);
        },
      ),
    ),
  );
}

LigneDeal _ligneDemo(
  int id,
  String client,
  String vehicule,
  EtatDeal etat,
  DateTime debut,
  DateTime fin,
) {
  return LigneDeal(
    client: client,
    vehicule: vehicule,
    deal: Deal.fromMap({
      'id': id,
      'vehicule_id': id,
      'client_id': id,
      'cree_par': 1,
      'date_creation': dateVersDb(debut),
      'date_debut': dateVersDb(debut),
      'date_fin': dateVersDb(fin),
      'date_fin_initiale': dateVersDb(fin),
      'tarif_journalier': 300.0,
      'montant_total': 600.0,
      'montant_modifie': 0,
      'frais_supplementaires': 0.0,
      'etat': etatVersDb(etat),
      'permis_ignore': 0,
      if (etat == EtatDeal.terminee) ...{
        'date_retour_reelle': dateVersDb(fin),
        'km_retour': 42000,
        'retour_par': 1,
      },
    }),
  );
}

class ListeDealsScreen extends StatefulWidget {
  const ListeDealsScreen({
    super.key,
    required this.charger,
    this.onRetour,
    this.onAnnuler,
  });

  final Future<List<LigneDeal>> Function() charger;
  final Future<bool?> Function(BuildContext context, LigneDeal ligne)? onRetour;
  final Future<void> Function(LigneDeal ligne)? onAnnuler;

  @override
  State<ListeDealsScreen> createState() => _ListeDealsScreenState();
}

class _ListeDealsScreenState extends State<ListeDealsScreen> {
  final _formatDate = DateFormat('dd/MM/yyyy HH:mm');
  late Future<List<LigneDeal>> _chargement;
  EtatDeal? _filtre;
  bool _actionEnCours = false;

  @override
  void initState() {
    super.initState();
    _chargement = widget.charger();
  }

  void _rafraichir() {
    setState(() => _chargement = widget.charger());
  }

  String _libelle(EtatDeal etat) => switch (etat) {
    EtatDeal.reservee => 'Réservée',
    EtatDeal.enCours => 'En cours',
    EtatDeal.terminee => 'Terminée',
    EtatDeal.annulee => 'Annulée',
  };

  MaterialColor _couleur(EtatDeal etat) => switch (etat) {
    EtatDeal.reservee => Colors.blue,
    EtatDeal.enCours => Colors.orange,
    EtatDeal.terminee => Colors.green,
    EtatDeal.annulee => Colors.red,
  };

  String _date(DateTime date) => _formatDate.format(date.toLocal());

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _afficherDetail(LigneDeal ligne) async {
    final deal = ligne.deal;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Deal n° ${deal.id}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Client : ${ligne.client}'),
              Text('Véhicule : ${ligne.vehicule}'),
              Text('État : ${_libelle(deal.etat)}'),
              Text('Début : ${_date(deal.dateDebut)}'),
              Text('Fin prévue : ${_date(deal.dateFin)}'),
              Text('Montant : ${deal.montantTotal.toStringAsFixed(2)} DH'),
              Text(
                'Frais supplémentaires : '
                '${deal.fraisSupplementaires.toStringAsFixed(2)} DH',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _ouvrirRetour(LigneDeal ligne) async {
    final ouvrir = widget.onRetour;
    if (ouvrir == null || _actionEnCours) return;

    setState(() => _actionEnCours = true);
    try {
      final enregistre = await ouvrir(context, ligne);
      if (mounted && enregistre == true) _rafraichir();
    } catch (_) {
      if (mounted) _message('Impossible d’ouvrir le retour.');
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<void> _annuler(LigneDeal ligne) async {
    final annuler = widget.onAnnuler;
    if (annuler == null || _actionEnCours) return;

    setState(() => _actionEnCours = true);
    try {
      final confirme = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Annuler la réservation ?'),
          content: Text('${ligne.vehicule} · ${ligne.client}'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Conserver'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirmer l’annulation'),
            ),
          ],
        ),
      );

      if (!mounted || confirme != true) return;
      await annuler(ligne);
      if (!mounted) return;
      _rafraichir();
      _message('Réservation annulée.');
    } on PermissionRefuseeException {
      if (mounted) _message('Permission P4 requise pour annuler.');
    } on TransitionInterditeException {
      if (mounted) {
        _rafraichir();
        _message('Cette réservation ne peut plus être annulée.');
      }
    } catch (_) {
      if (mounted) _message('Impossible d’annuler cette réservation.');
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Widget _carte(LigneDeal ligne) {
    final deal = ligne.deal;
    final couleur = _couleur(deal.etat);
    final retourPossible =
        deal.etat == EtatDeal.enCours && widget.onRetour != null;
    final annulationPossible =
        deal.etat == EtatDeal.reservee && widget.onAnnuler != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(ligne.client),
              subtitle: Text(
                '${ligne.vehicule}\n'
                '${_date(deal.dateDebut)} → ${_date(deal.dateFin)}',
              ),
              onTap: () => _afficherDetail(ligne),
            ),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  label: Text(
                    _libelle(deal.etat),
                    style: TextStyle(color: couleur.shade900),
                  ),
                  backgroundColor: couleur.shade50,
                ),
                if (retourPossible)
                  TextButton(
                    onPressed: _actionEnCours
                        ? null
                        : () => _ouvrirRetour(ligne),
                    child: const Text('Retour du véhicule'),
                  ),
                if (annulationPossible)
                  TextButton(
                    onPressed: _actionEnCours ? null : () => _annuler(ligne),
                    child: const Text('Annuler la réservation'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Liste des Deals'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _rafraichir,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    ChoiceChip(
                      label: const Text('Tous'),
                      selected: _filtre == null,
                      onSelected: (_) => setState(() => _filtre = null),
                    ),
                    for (final etat in EtatDeal.values)
                      ChoiceChip(
                        label: Text(_libelle(etat)),
                        selected: _filtre == etat,
                        onSelected: (_) => setState(() => _filtre = etat),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<List<LigneDeal>>(
                  future: _chargement,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Impossible de charger les Deals.'),
                            TextButton(
                              onPressed: _rafraichir,
                              child: const Text('Réessayer'),
                            ),
                          ],
                        ),
                      );
                    }
                    final lignes = snapshot.requireData
                        .where(
                          (ligne) =>
                              _filtre == null || ligne.deal.etat == _filtre,
                        )
                        .toList(growable: false);
                    if (lignes.isEmpty) {
                      return const Center(
                        child: Text('Aucun Deal dans cet état.'),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      itemCount: lignes.length,
                      itemBuilder: (context, index) => _carte(lignes[index]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
