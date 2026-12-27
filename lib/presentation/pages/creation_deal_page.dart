import 'package:material_ui/material_ui.dart';
import 'package:nyx_erp_location/ui/nyx_theme.dart';
import 'package:nyx_erp_location/ui/nyx_layout.dart';

import '../../database/client_repository.dart';
import '../../models/client.dart';
import '../../models/deal.dart';
import '../../models/utilisateur.dart';
import '../../models/vehicule.dart';
import '../../screens/deal_screen_reel.dart';
import '../../services/tarification_service.dart';

class CreationDealPage extends StatefulWidget {
  const CreationDealPage({
    super.key,
    required this.vehicule,
    required this.utilisateur,
    required this.debut,
    required this.fin,
  });

  final Vehicule vehicule;
  final Utilisateur utilisateur;
  final DateTime debut;
  final DateTime fin;

  @override
  State<CreationDealPage> createState() => _CreationDealPageState();
}

class _CreationDealPageState extends State<CreationDealPage> {
  final _formKey = GlobalKey<FormState>();

  final ClientRepository _clientRepository = ClientRepository();
  final TarificationService _tarificationService = TarificationService();

  late DateTime _debut;
  late DateTime _fin;

  late Future<List<Client>> _clientsFuture;

  Client? _clientSelectionne;

  bool _locationDirecte = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _debut = widget.debut;
    _fin = widget.fin;

    _clientsFuture = _chargerClients();
  }

  Future<List<Client>> _chargerClients() {
    return _clientRepository.lireTous();
  }

  String _formatDate(DateTime date) {
    final jour = date.day.toString().padLeft(2, '0');
    final mois = date.month.toString().padLeft(2, '0');

    final heure = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$jour/$mois/${date.year} $heure:$minute';
  }

  String _formatMontant(double montant) {
    return '${montant.toStringAsFixed(2)} DH';
  }

  Future<void> _choisirDate(bool choisirDebut) async {
    final today = DateTime.now();
    final minimum = DateTime(today.year, today.month, today.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: choisirDebut ? _debut : _fin,
      firstDate: minimum,
      lastDate: DateTime(2100),
      helpText: choisirDebut ? 'Date de début' : 'Date de retour',
      cancelText: 'Annuler',
      confirmText: 'Confirmer',
    );

    if (picked == null || !mounted) return;

    setState(() {
      if (choisirDebut) {
        _debut = DateTime(
          picked.year, picked.month, picked.day, _debut.hour, _debut.minute,
        );

        if (!_fin.isAfter(_debut)) {
          _fin = _debut.add(const Duration(days: 1));
        }
      } else {
        _fin = DateTime(
          picked.year, picked.month, picked.day, _fin.hour, _fin.minute,
        );
      }
    });
  }

  double get _montantEstime {
    if (!_fin.isAfter(_debut)) return 0;
    return _tarificationService.calculerMontant(
      widget.vehicule.tarifJournalier,
      _debut,
      _fin,
    );
  }

  Future<void> _ouvrirEcranDeal() async {
    if (_isLoading || _formKey.currentState?.validate() != true) return;

    final client = _clientSelectionne;
    final utilisateurId = widget.utilisateur.id;

    if (client == null ||
        client.id == null ||
        widget.vehicule.id == null ||
        utilisateurId == null) {
      _afficherMessage(
        'Données utilisateur, client ou véhicule invalides.',
        erreur: true,
      );
      return;
    }

    if (!_fin.isAfter(_debut)) {
      _afficherMessage(
        'La date de retour doit être après la date de début.',
        erreur: true,
      );
      return;
    }

    if (!widget.utilisateur.actif) {
      _afficherMessage(
        'Votre compte utilisateur est inactif.',
        erreur: true,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final deal = await Navigator.of(context).push<Deal>(
        MaterialPageRoute<Deal>(
          builder: (_) => DealScreenReel(
            client: client,
            vehicule: widget.vehicule,
            debut: _debut,
            fin: _fin,
            utilisateurId: utilisateurId,
            locationDirecte: _locationDirecte,
            retournerDealEnregistre: true,
          ),
        ),
      );

      if (mounted && deal != null) {
        Navigator.of(context).pop<Deal>(deal);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _afficherMessage(String message, {bool erreur = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: erreur ? NyxColors.errorToast : NyxColors.successToast,
      ),
    );
  }

  Widget _buildVehicleInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.directions_car, color: NyxColors.accent),
                SizedBox(width: 8),
                Text(
                  'Véhicule sélectionné',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${widget.vehicule.marque} ${widget.vehicule.modele}',
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text('Immatriculation : ${widget.vehicule.immatriculation}'),
            const SizedBox(height: 8),
            Text(
              'Tarif journalier : '
              '${_formatMontant(widget.vehicule.tarifJournalier)}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClientSelector() {
    return FutureBuilder<List<Client>>(
      future: _clientsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Column(
            children: [
              const Text('Impossible de charger les clients.'),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _clientsFuture = _chargerClients();
                  });
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          );
        }

        final clients = snapshot.data ?? [];

        if (clients.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Aucun client enregistré. '
                'Ajoutez d’abord un client avant de créer un contrat.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return DropdownButtonFormField<Client>(
          initialValue: _clientSelectionne,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'Sélectionner un client',
            prefixIcon: const Icon(Icons.person_outline),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          items: clients.map((client) {
            return DropdownMenuItem<Client>(
              value: client,
              child: Text(
                '${client.nom} ${client.prenom} - ${client.cin}',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: (client) {
            setState(() {
              _clientSelectionne = client;
            });
          },
          validator: (client) {
            if (client == null) {
              return 'Veuillez sélectionner un client.';
            }
            return null;
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouveau contrat')),
      body: NyxBackdrop(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Création d’un Deal',
                        style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Utilisateur : ${widget.utilisateur.nomComplet}',
                        style: TextStyle(color: NyxColors.muted),
                      ),

                      const SizedBox(height: 22),

                      _buildVehicleInfo(),

                      const SizedBox(height: 22),

                      NyxPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Client',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),

                            const SizedBox(height: 12),

                            _buildClientSelector(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      NyxPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Période de location',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),

                            const SizedBox(height: 12),

                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _choisirDate(true),
                                    child: Column(
                                      children: [
                                        const Text('Début'),
                                        const SizedBox(height: 6),
                                        Text(_formatDate(_debut)),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 12),

                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _choisirDate(false),
                                    child: Column(
                                      children: [
                                        const Text('Retour'),
                                        const SizedBox(height: 6),
                                        Text(_formatDate(_fin)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                'Location directe',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: const Text('Sinon, créer une réservation.'),
                              value: _locationDirecte,
                              onChanged: (value) {
                                setState(() {
                                  _locationDirecte = value;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      Card(
                        color: NyxColors.raised,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              const Text(
                                'Montant estimé',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),

                              const SizedBox(height: 8),

                              Text(
                                _formatMontant(_montantEstime),
                                style: const TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.bold,
                                  color: NyxColors.accent,
                                ),
                              ),

                              const SizedBox(height: 6),

                              const Text(
                                'Le montant définitif sera enregistré '
                                'dans le Deal.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 26),

                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _ouvrirEcranDeal,
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: NyxColors.onAction,
                                  ),
                                )
                              : const Icon(Icons.check_circle_outline),
                          label: Text(
                            _isLoading ? 'Ouverture…' : 'Continuer vers le Deal',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
