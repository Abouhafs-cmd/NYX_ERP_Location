import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/alerte_service.dart';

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
  });

  final String client;
  final String vehicule;
  final DateTime debut;
  final DateTime fin;
  final DateTime expirationPermis;
  final double montant;
  final double totalPaye;

  @override
  State<DealScreen> createState() => _DealScreenState();
}

class _PaiementSaisi {
  const _PaiementSaisi(this.centimes, this.mode);

  final int centimes;
  final String mode;
}

class _DealScreenState extends State<DealScreen> {
  final _controleMontant = TextEditingController();
  final _paiements = <_PaiementSaisi>[];
  String _mode = 'Espèces';
  String? _erreurMontant;

  @override
  void dispose() {
    _controleMontant.dispose();
    super.dispose();
  }

  void _ajouterPaiement() {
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
      _paiements.add(_PaiementSaisi((montant * 100).round(), _mode));
      _erreurMontant = null;
    });
    _controleMontant.clear();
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

    final alertes = AlerteService().alertesDeal(
      expirationPermis: widget.expirationPermis,
      finPrevue: widget.fin,
      estLocation: true,
      solde: solde / 100,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Nouveau Deal')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                title: const Text('Client'),
                subtitle: Text(widget.client),
              ),
              ListTile(
                title: const Text('Véhicule'),
                subtitle: Text(widget.vehicule),
              ),
              ListTile(
                title: const Text('Période de location'),
                subtitle: Text(
                  '${formatDate.format(widget.debut)} au '
                  '${formatDate.format(widget.fin)}',
                ),
              ),
              const Divider(),
              ListTile(title: Text('Montant total : ${_argent(montant)}')),
              ListTile(title: Text('Total payé : ${_argent(totalPaye)}')),
              ListTile(title: Text('Solde restant : ${_argent(solde)}')),
              for (final alerte in alertes)
                Card(
                  color: Colors.orange.shade50,
                  child: ListTile(
                    leading: const Icon(
                      Icons.warning_amber,
                      color: Colors.deepOrange,
                    ),
                    title: Text(alerte),
                  ),
                ),
              const SizedBox(height: 16),
              TextField(
                controller: _controleMontant,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Montant du paiement (DH)',
                  errorText: _erreurMontant,
                ),
                onSubmitted: (_) => _ajouterPaiement(),
              ),
              DropdownButton<String>(
                value: _mode,
                items: const [
                  DropdownMenuItem(value: 'Espèces', child: Text('Espèces')),
                  DropdownMenuItem(value: 'Carte', child: Text('Carte')),
                ],
                onChanged: (mode) {
                  if (mode != null) {
                    setState(() => _mode = mode);
                  }
                },
              ),
              FilledButton(
                onPressed: _ajouterPaiement,
                child: const Text('Ajouter le paiement'),
              ),
              for (final paiement in _paiements)
                ListTile(
                  title: Text(_argent(paiement.centimes)),
                  subtitle: Text(paiement.mode),
                ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () async {
                  final accord = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Officialiser le Deal'),
                      content: Text(
                        alertes.isEmpty
                            ? 'Continuer la simulation ?'
                            : '${alertes.join('\n')}\n\n'
                                  'Continuer malgré ces alertes ?',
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

                  if (!context.mounted || accord != true) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Simulation : confirmation acceptée.'),
                    ),
                  );
                },
                child: const Text('Officialiser'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
