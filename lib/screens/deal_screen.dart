import 'package:flutter/material.dart';
import 'package:nyx_erp_location/ui/nyx_theme.dart';
import 'package:nyx_erp_location/ui/nyx_layout.dart';
import 'package:intl/intl.dart';

import '../services/alerte_service.dart';
import '../services/exceptions.dart';

void main() {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: DealScreen(
        client: 'Client Démo',
        vehicule: 'Dacia Logan',
        debut: DateTime(2026, 12, 20, 10),
        fin: DateTime(2026, 12, 22, 12),
        expirationPermis: DateTime(2026, 12, 21),
        montant: 900,
        totalPaye: 200,
      ),
    ),
  );
}

class PaiementBrouillon {
  const PaiementBrouillon(this.centimes, this.mode);

  final int centimes;
  final String mode;

  double get montant => centimes / 100;
}

class DealScreen extends StatefulWidget {
  const DealScreen({
    super.key,
    required this.client,
    required this.vehicule,
    required this.debut,
    required this.fin,
    required this.expirationPermis,
    required this.montant,
    required this.totalPaye,
    this.estLocation = true,
    this.calculerAlertes,
    this.onOfficialiser,
  });

  final String client;
  final String vehicule;
  final DateTime debut;
  final DateTime fin;
  final DateTime expirationPermis;
  final double montant;
  final double totalPaye;
  final bool estLocation;
  final List<String> Function(double totalPaye)? calculerAlertes;
  final Future<int> Function(List<PaiementBrouillon> paiements)? onOfficialiser;

  @override
  State<DealScreen> createState() => _DealScreenState();
}

class _DealScreenState extends State<DealScreen> {
  final _controleMontant = TextEditingController();
  final _paiements = <PaiementBrouillon>[];

  String _mode = 'Espèces';
  String? _erreurMontant;
  bool _enCours = false;
  int? _dealId;

  bool get _lectureSeule => _enCours || _dealId != null;

  @override
  void dispose() {
    _controleMontant.dispose();
    super.dispose();
  }

  void _ajouterPaiement() {
    if (_lectureSeule) return;

    final saisie = _controleMontant.text.trim().replaceAll(',', '.');
    final montant = double.tryParse(saisie);

    if (montant == null ||
        !(montant * 100).isFinite ||
        montant <= 0 ||
        !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(saisie)) {
      setState(() {
        _erreurMontant =
            'Saisissez un montant positif avec 2 décimales au maximum.';
      });
      return;
    }

    setState(() {
      _paiements.add(PaiementBrouillon((montant * 100).round(), _mode));
      _erreurMontant = null;
    });
    _controleMontant.clear();
  }

  Future<void> _officialiser(List<String> alertes) async {
    if (_lectureSeule) return;

    setState(() => _enCours = true);

    try {
      final sauvegarder = widget.onOfficialiser;

      final accord = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Officialiser le Deal'),
          content: Text(
            alertes.isEmpty
                ? 'Confirmer ce Deal ?'
                : '${alertes.join('\n')}\n\nContinuer malgré ces alertes ?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Continuer'),
            ),
          ],
        ),
      );

      if (!mounted || accord != true) return;

      if (sauvegarder == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Simulation : confirmation acceptée.')),
        );
        return;
      }

      final id = await sauvegarder(
        List<PaiementBrouillon>.unmodifiable(_paiements),
      );
      if (!mounted) return;

      setState(() => _dealId = id);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Deal n° $id enregistré.')));
    } on ChevauchementException {
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Véhicule indisponible'),
          content: const Text(
            'Ce véhicule vient d’être réservé sur cette période.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enregistrement impossible. Réessayez.')),
      );
    } finally {
      if (mounted) {
        setState(() => _enCours = false);
      }
    }
  }

  String _argent(int centimes) => '${(centimes / 100).toStringAsFixed(2)} DH';

  @override
  Widget build(BuildContext context) {
    final montant = (widget.montant * 100).round();
    final totalPaye = _paiements.fold<int>(
      (widget.totalPaye * 100).round(),
      (total, paiement) => total + paiement.centimes,
    );
    final solde = montant - totalPaye;
    final formatDate = DateFormat('dd/MM/yyyy HH:mm');

    final alertes =
        widget.calculerAlertes?.call(totalPaye / 100) ??
        AlerteService().alertesDeal(
          expirationPermis: widget.expirationPermis,
          finPrevue: widget.fin,
          estLocation: widget.estLocation,
          solde: solde / 100,
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Nouveau Deal')),
      body: NyxBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                NyxPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: const Text('Client'),
                        subtitle: Text(widget.client),
                      ),
                      ListTile(
                        leading: const Icon(Icons.directions_car_outlined),
                        title: const Text('Véhicule'),
                        subtitle: Text(widget.vehicule),
                      ),
                      ListTile(
                        leading: const Icon(Icons.date_range),
                        title: Text(
                          widget.estLocation
                              ? 'Période de location'
                              : 'Période de réservation',
                        ),
                        subtitle: Text(
                          '${formatDate.format(widget.debut)} au '
                          '${formatDate.format(widget.fin)}',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                NyxPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListTile(title: Text('Montant total : ${_argent(montant)}')),
                      ListTile(title: Text('Total payé : ${_argent(totalPaye)}')),
                      ListTile(
                        leading: const Icon(Icons.account_balance_wallet_outlined, color: NyxColors.accent),
                        title: Text(
                          'Solde restant : ${_argent(solde)}',
                          style: const TextStyle(
                            color: NyxColors.accent, fontSize: 19, fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final alerte in alertes)
                  Card(
                    color: NyxColors.amberSurface,
                    child: ListTile(
                      leading: const Icon(
                        Icons.warning_amber,
                        color: NyxColors.amber,
                      ),
                      title: Text(alerte),
                    ),
                  ),
                const SizedBox(height: 16),
                NyxPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _controleMontant,
                        enabled: !_lectureSeule,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Montant du paiement (DH)',
                          errorText: _erreurMontant,
                        ),
                        onSubmitted: (_) => _ajouterPaiement(),
                      ),
                      const SizedBox(height: 10),
                      DropdownButton<String>(
                        isExpanded: true,
                        dropdownColor: NyxColors.surface,
                        value: _mode,
                        items: const [
                          DropdownMenuItem(value: 'Espèces', child: Text('Espèces')),
                          DropdownMenuItem(value: 'Carte', child: Text('Carte')),
                        ],
                        onChanged: _lectureSeule
                            ? null
                            : (mode) {
                                if (mode != null) {
                                  setState(() => _mode = mode);
                                }
                              },
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: _lectureSeule ? null : _ajouterPaiement,
                        child: const Text('Ajouter le paiement'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final paiement in _paiements)
                  ListTile(
                    title: Text(_argent(paiement.centimes)),
                    subtitle: Text(paiement.mode),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _lectureSeule ? null : () => _officialiser(alertes),
                  child: Text(
                    _dealId == null
                        ? (_enCours ? 'Enregistrement…' : 'Officialiser')
                        : 'Deal n° $_dealId officialisé',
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
