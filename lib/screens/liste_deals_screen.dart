import 'package:flutter/material.dart';
import 'package:nyx_erp_location/ui/nyx_theme.dart';
import 'package:nyx_erp_location/ui/nyx_layout.dart';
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
    this.expirationPermis,
  });

  final Deal deal;
  final String client;
  final String vehicule;
  final DateTime? expirationPermis;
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
    this.onModifierDates,
    this.onCorrigerMontant,
    this.onPaiements,
  });

  final Future<List<LigneDeal>> Function() charger;
  final Future<bool?> Function(BuildContext context, LigneDeal ligne)? onRetour;
  final Future<void> Function(LigneDeal ligne)? onAnnuler;
  final Future<Deal> Function(
    LigneDeal ligne,
    DateTimeRange periode, {
    required bool permisIgnore,
  })? onModifierDates;
  final Future<void> Function(LigneDeal ligne, double montant)?
      onCorrigerMontant;
  final Future<void> Function(BuildContext context, LigneDeal ligne)?
      onPaiements;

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

  Color _couleur(EtatDeal etat) => switch (etat) {
    EtatDeal.reservee => NyxColors.accent,
    EtatDeal.enCours => NyxColors.amber,
    EtatDeal.terminee => NyxColors.green,
    EtatDeal.annulee => NyxColors.red,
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

  Future<void> _ouvrirModificationDates(LigneDeal ligne) async {
    final modifier = widget.onModifierDates;
    if (modifier == null || _actionEnCours) return;

    setState(() => _actionEnCours = true);
    try {
      final deal = await showDialog<Deal>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _DialogueModificationDates(
          ligne: ligne,
          enregistrer: (periode, permisIgnore) =>
              modifier(ligne, periode, permisIgnore: permisIgnore),
        ),
      );
      if (!mounted || deal == null) return;
      _rafraichir();
      _message(
        'Dates enregistrées. Montant : ${deal.montantTotal.toStringAsFixed(2)} DH.',
      );
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<void> _ouvrirCorrectionMontant(LigneDeal ligne) async {
    final corriger = widget.onCorrigerMontant;
    if (corriger == null || _actionEnCours) return;

    setState(() => _actionEnCours = true);
    try {
      final montant = await showDialog<double>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _DialogueCorrectionMontant(
          montantActuel: ligne.deal.montantTotal,
          enregistrer: (montant) => corriger(ligne, montant),
        ),
      );
      if (!mounted || montant == null) return;
      _rafraichir();
      _message('Montant corrigé : ${montant.toStringAsFixed(2)} DH.');
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<void> _ouvrirPaiements(LigneDeal ligne) async {
    final ouvrir = widget.onPaiements;
    if (ouvrir == null || _actionEnCours) return;

    setState(() => _actionEnCours = true);
    try {
      await ouvrir(context, ligne);
    } catch (_) {
      if (mounted) _message('Impossible d’ouvrir les paiements.');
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
    final dealModifiable =
        (deal.etat == EtatDeal.reservee || deal.etat == EtatDeal.enCours) &&
        deal.id != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 46, height: 46,
                decoration: BoxDecoration(
                  color: couleur.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(Icons.description_outlined, color: couleur),
              ),
              trailing: IconButton(
                tooltip: 'Détails du Deal',
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _afficherDetail(ligne),
              ),
              title: Text(ligne.client, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${ligne.vehicule}\n'
                '${_date(deal.dateDebut)} → ${_date(deal.dateFin)}',
              ),
              onTap: () => _afficherDetail(ligne),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 8),
              child: Text(
                '${deal.montantTotal.toStringAsFixed(2)} DH',
                style: const TextStyle(
                  color: NyxColors.accent, fontSize: 16, fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Divider(),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  label: Text(
                    _libelle(deal.etat),
                    style: TextStyle(color: couleur, fontWeight: FontWeight.w600),
                  ),
                  backgroundColor: couleur.withValues(alpha: 0.12),
                  side: BorderSide(color: couleur.withValues(alpha: 0.45)),
                ),
                if (retourPossible)
                  FilledButton.icon(
                    onPressed: _actionEnCours
                        ? null
                        : () => _ouvrirRetour(ligne),
                    icon: const Icon(Icons.assignment_return_outlined, size: 18),
                    label: const Text('Retour du véhicule'),
                  ),
                if (dealModifiable && widget.onModifierDates != null)
                  TextButton(
                    onPressed: _actionEnCours
                        ? null
                        : () => _ouvrirModificationDates(ligne),
                    child: Text(
                      deal.etat == EtatDeal.enCours
                          ? 'Prolonger'
                          : 'Modifier les dates',
                    ),
                  ),
                if (dealModifiable && widget.onCorrigerMontant != null)
                  TextButton(
                    onPressed: _actionEnCours
                        ? null
                        : () => _ouvrirCorrectionMontant(ligne),
                    child: const Text('Corriger le montant'),
                  ),
                if (deal.id != null && widget.onPaiements != null)
                  OutlinedButton.icon(
                    onPressed: _actionEnCours
                        ? null
                        : () => _ouvrirPaiements(ligne),
                    icon: const Icon(Icons.payment, size: 18),
                    label: const Text('Paiements'),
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
      body: NyxBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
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
      ),
    );
  }
}

class _DialogueModificationDates extends StatefulWidget {
  const _DialogueModificationDates({
    required this.ligne,
    required this.enregistrer,
  });

  final LigneDeal ligne;
  final Future<Deal> Function(DateTimeRange periode, bool permisIgnore)
      enregistrer;

  @override
  State<_DialogueModificationDates> createState() =>
      _DialogueModificationDatesState();
}

class _DialogueModificationDatesState
    extends State<_DialogueModificationDates> {
  final _formatDate = DateFormat('dd/MM/yyyy HH:mm');
  late DateTime _debut;
  late DateTime _fin;
  bool _enregistrement = false;
  String? _erreur;

  bool get _permisExpire {
    final expiration = widget.ligne.expirationPermis;
    return expiration != null && expiration.isBefore(_fin);
  }

  @override
  void initState() {
    super.initState();
    _debut = widget.ligne.deal.dateDebut;
    _fin = widget.ligne.deal.dateFin;
  }

  String _date(DateTime date) => _formatDate.format(date.toLocal());

  Future<void> _choisirDateHeure({required bool debut}) async {
    final initiale = (debut ? _debut : _fin).toLocal();
    final premierJour = DateTime(1900);
    final dernierJour = DateTime(2100, 12, 31);
    final date = await showDatePicker(
      context: context,
      initialDate: initiale,
      firstDate: initiale.isBefore(premierJour) ? initiale : premierJour,
      lastDate: initiale.isAfter(dernierJour) ? initiale : dernierJour,
      helpText: debut ? 'Date de début' : 'Date de fin',
    );
    if (!mounted || date == null) return;

    final heureInitiale = TimeOfDay.fromDateTime(initiale);
    final heure = await showTimePicker(
      context: context,
      initialTime: heureInitiale,
      helpText: debut ? 'Heure de début' : 'Heure de fin',
    );
    if (!mounted || heure == null) return;
    if (DateUtils.isSameDay(date, initiale) && heure == heureInitiale) return;

    final selection = DateTime(
      date.year,
      date.month,
      date.day,
      heure.hour,
      heure.minute,
    );
    setState(() {
      if (debut) {
        _debut = selection;
      } else {
        _fin = selection;
      }
      _erreur = null;
    });
  }

  Future<void> _enregistrer() async {
    if (_enregistrement) return;

    setState(() {
      _enregistrement = true;
      _erreur = null;
    });
    try {
      final deal = await widget.enregistrer(
        DateTimeRange(start: _debut, end: _fin),
        _permisExpire,
      );
      if (mounted) Navigator.of(context).pop<Deal>(deal);
    } catch (erreur) {
      if (!mounted) return;
      setState(() {
        _erreur = switch (erreur) {
          ChevauchementException() =>
            'Ce véhicule est indisponible sur la nouvelle période.',
          TransitionInterditeException() =>
            'Ce Deal a changé d’état. Actualisez la liste.',
          ArgumentError(:final message) =>
            message?.toString() ?? 'Vérifiez la période saisie.',
          _ => 'Impossible d’enregistrer les nouvelles dates.',
        };
      });
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deal = widget.ligne.deal;
    final debutModifiable = deal.etat == EtatDeal.reservee;
    final datesValides = _fin.isAfter(_debut);
    final datesModifiees =
        !_debut.isAtSameMomentAs(deal.dateDebut) ||
        !_fin.isAtSameMomentAs(deal.dateFin);
    final erreur = datesValides
        ? _erreur
        : 'La date de fin doit être après la date de début.';

    return PopScope<Deal>(
      canPop: !_enregistrement,
      child: AlertDialog(
        title: Text(debutModifiable ? 'Modifier les dates' : 'Prolonger le Deal'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (debutModifiable)
                OutlinedButton.icon(
                  onPressed: _enregistrement
                      ? null
                      : () => _choisirDateHeure(debut: true),
                  icon: const Icon(Icons.calendar_month),
                  label: Text('Début : ${_date(_debut)}'),
                )
              else
                Text('Début : ${_date(_debut)}'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _enregistrement
                    ? null
                    : () => _choisirDateHeure(debut: false),
                icon: const Icon(Icons.calendar_month),
                label: Text('Fin : ${_date(_fin)}'),
              ),
              const SizedBox(height: 8),
              const Text('Le montant du Deal sera recalculé.'),
              if (_permisExpire) ...[
                const SizedBox(height: 8),
                Text(
                  'Le permis du client expire avant la nouvelle fin.',
                  style: TextStyle(color: NyxColors.amber),
                ),
              ],
              if (erreur != null) ...[
                const SizedBox(height: 8),
                Text(
                  erreur,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _enregistrement ? null : () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: _enregistrement || !datesValides || !datesModifiees
                ? null
                : _enregistrer,
            child: Text(
              _enregistrement
                  ? 'Enregistrement…'
                  : _permisExpire
                  ? 'Enregistrer malgré l’alerte'
                  : 'Enregistrer',
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogueCorrectionMontant extends StatefulWidget {
  const _DialogueCorrectionMontant({
    required this.montantActuel,
    required this.enregistrer,
  });

  final double montantActuel;
  final Future<void> Function(double montant) enregistrer;

  @override
  State<_DialogueCorrectionMontant> createState() =>
      _DialogueCorrectionMontantState();
}

class _DialogueCorrectionMontantState
    extends State<_DialogueCorrectionMontant> {
  static final _formatMontant = RegExp(r'^\d+(\.\d{1,2})?$');
  late final TextEditingController _controleMontant;
  bool _enregistrement = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _controleMontant = TextEditingController(
      text: widget.montantActuel.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _controleMontant.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (_enregistrement) return;

    final saisie = _controleMontant.text.trim().replaceAll(',', '.');
    final montant = double.tryParse(saisie);
    if (montant == null || !montant.isFinite || !_formatMontant.hasMatch(saisie)) {
      setState(() {
        _erreur = 'Saisissez un montant positif ou nul, avec 2 décimales au maximum.';
      });
      return;
    }
    if (montant.toStringAsFixed(2) == widget.montantActuel.toStringAsFixed(2)) {
      setState(() => _erreur = 'Saisissez un montant différent.');
      return;
    }

    setState(() {
      _enregistrement = true;
      _erreur = null;
    });
    try {
      await widget.enregistrer(montant);
      if (mounted) Navigator.of(context).pop<double>(montant);
    } catch (erreur) {
      if (!mounted) return;
      setState(() {
        _erreur = switch (erreur) {
          PermissionRefuseeException() =>
            'La permission P1 est requise pour corriger le montant.',
          TransitionInterditeException() =>
            'Ce Deal a changé d’état. Actualisez la liste.',
          ArgumentError(:final message) =>
            message?.toString() ?? 'Vérifiez le montant saisi.',
          _ => 'Impossible de corriger le montant.',
        };
      });
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<double>(
      canPop: !_enregistrement,
      child: AlertDialog(
        title: const Text('Corriger le montant'),
        content: SizedBox(
          width: 320,
          child: TextField(
            controller: _controleMontant,
            enabled: !_enregistrement,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onSubmitted: (_) => _enregistrer(),
            onChanged: (_) {
              if (_erreur != null) setState(() => _erreur = null);
            },
            decoration: InputDecoration(
              labelText: 'Nouveau montant (DH)',
              errorText: _erreur,
              errorMaxLines: 3,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _enregistrement ? null : () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: _enregistrement ? null : _enregistrer,
            child: Text(_enregistrement ? 'Enregistrement…' : 'Enregistrer'),
          ),
        ],
      ),
    );
  }
}
