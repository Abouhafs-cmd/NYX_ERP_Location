import 'package:flutter/material.dart';
import 'package:nyx_erp_location/ui/nyx_theme.dart';
import 'package:nyx_erp_location/ui/nyx_layout.dart';
import 'package:intl/intl.dart';

import '../database/database_helper.dart';
import '../services/exceptions.dart';
import '../services/historique_paiements_service.dart';

class HistoriquePaiementsScreen extends StatefulWidget {
  const HistoriquePaiementsScreen({
    super.key,
    required this.dealId,
    required this.client,
    required this.vehicule,
    required this.utilisateurId,
  });

  final int dealId;
  final String client;
  final String vehicule;
  final int utilisateurId;

  @override
  State<HistoriquePaiementsScreen> createState() =>
      _HistoriquePaiementsScreenState();
}

class _HistoriquePaiementsScreenState extends State<HistoriquePaiementsScreen> {
  final _formatDate = DateFormat('dd/MM/yyyy HH:mm');
  late Future<HistoriquePaiements> _chargement;
  bool _annulationEnCours = false;

  @override
  void initState() {
    super.initState();
    _chargement = _charger();
  }

  Future<HistoriquePaiements> _charger() async {
    final dealId = widget.dealId;
    final utilisateurId = widget.utilisateurId;
    final db = await DatabaseHelper.instance.database;
    return HistoriquePaiementsService(db).consulter(
      dealId,
      utilisateurId,
    );
  }

  void _message(String texte) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _annuler(int paiementId, String montant) async {
    if (_annulationEnCours) return;

    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Annuler ce paiement ?'),
        content: Text('Le solde sera recalculé après l’annulation de $montant.'),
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
    if (!mounted || confirme != true || _annulationEnCours) return;

    final utilisateurId = widget.utilisateurId;
    setState(() => _annulationEnCours = true);
    try {
      final db = await DatabaseHelper.instance.database;
      await HistoriquePaiementsService(db).annuler(
        paiementId,
        utilisateurId,
      );
      if (mounted) _message('Paiement annulé.');
    } on PermissionRefuseeException {
      if (mounted) _message('Permission P2 requise.');
    } on StateError catch (erreur) {
      if (mounted) _message(erreur.message);
    } catch (_) {
      if (mounted) _message('Impossible d’annuler ce paiement.');
    } finally {
      if (mounted) {
        setState(() {
          _annulationEnCours = false;
          _chargement = _charger();
        });
      }
    }
  }

  Widget _cartePaiement(Map<String, Object?> paiement, bool peutAnnuler) {
    final montant = '${(paiement['montant'] as num).toStringAsFixed(2)} DH';
    final date = DateTime.tryParse(paiement['date'] as String);
    final mode = switch (paiement['mode']) {
      'ESPECES' => 'Espèces',
      'CARTE' => 'Carte',
      _ => 'Autre',
    };
    final annule = paiement['annule'] == 1;

    return Card(
      child: ListTile(
        leading: Icon(
          paiement['mode'] == 'CARTE' ? Icons.credit_card : Icons.payments_outlined,
          color: annule ? NyxColors.muted : NyxColors.accent,
        ),
        title: Text(
          montant,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: annule ? NyxColors.muted : NyxColors.text,
          ),
        ),
        subtitle: Text(
          date == null ? mode : '$mode · ${_formatDate.format(date.toLocal())}',
        ),
        trailing: annule
            ? const Chip(
                label: Text('Annulé', style: TextStyle(color: NyxColors.red)),
                backgroundColor: NyxColors.redSurface,
              )
            : peutAnnuler
                ? TextButton(
                    onPressed: _annulationEnCours
                        ? null
                        : () => _annuler(paiement['id'] as int, montant),
                    child: const Text('Annuler'),
                  )
                : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: !_annulationEnCours,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Historique des paiements'),
          actions: [
            IconButton(
              tooltip: 'Actualiser',
              onPressed: _annulationEnCours
                  ? null
                  : () => setState(() => _chargement = _charger()),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: NyxBackdrop(
          child: FutureBuilder<HistoriquePaiements>(
            future: _chargement,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                final message = snapshot.error is PermissionRefuseeException
                    ? 'Un compte actif est requis.'
                    : 'Impossible de charger les paiements.';
                return Center(child: Text(message));
              }

              final historique = snapshot.requireData;
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    children: [
                      NyxPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ListTile(
                              leading: const Icon(Icons.person_outline),
                              title: Text(widget.client),
                              subtitle: Text(widget.vehicule),
                            ),
                            ListTile(
                              title: const Text('Solde restant'),
                              trailing: Text(
                                '${historique.solde.toStringAsFixed(2)} DH',
                                style: const TextStyle(
                                  color: NyxColors.accent, fontSize: 18, fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: historique.paiements.isEmpty
                            ? const Center(
                                child: Text('Aucun paiement enregistré.'),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(12),
                                itemCount: historique.paiements.length,
                                itemBuilder: (context, index) => _cartePaiement(
                                  historique.paiements[index],
                                  historique.peutAnnuler,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
