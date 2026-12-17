import 'package:material_ui/material_ui.dart';

import '../../database/client_repository.dart';
import '../../models/client.dart';
import '../../models/deal.dart';
import '../../models/utilisateur.dart';
import '../../models/vehicule.dart';
import '../../services/deal_service.dart';
import '../../services/exceptions.dart';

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
  final DealService _dealService = DealService();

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

    return '$jour/$mois/${date.year}';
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
        _debut = DateTime(picked.year, picked.month, picked.day);

        if (!_fin.isAfter(_debut)) {
          _fin = _debut.add(const Duration(days: 1));
        }
      } else {
        _fin = DateTime(picked.year, picked.month, picked.day);
      }
    });
  }

  double get _montantEstime {
    final minutes = _fin.difference(_debut).inMinutes;
    final jours = minutes <= 0 ? 0 : (minutes + 1439) ~/ 1440;

    return widget.vehicule.tarifJournalier * jours;
  }

  Future<bool> _confirmerDeal(
    Deal deal,
    Client client,
    List<String> alertes,
  ) async {
    final montant = deal.montantTotal;

    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Confirmation du contrat'),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Véhicule',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${widget.vehicule.marque} '
                      '${widget.vehicule.modele}',
                    ),
                    Text(widget.vehicule.immatriculation),

                    const SizedBox(height: 16),

                    const Text(
                      'Client',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('${client.nom} ${client.prenom}'),
                    Text('CIN : ${client.cin}'),

                    const SizedBox(height: 16),

                    const Text(
                      'Période',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('Début : ${_formatDate(_debut)}'),
                    Text('Retour : ${_formatDate(_fin)}'),

                    const SizedBox(height: 16),

                    const Divider(),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Tarif journalier :'),
                        Text(_formatMontant(widget.vehicule.tarifJournalier)),
                      ],
                    ),

                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Montant total :',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          _formatMontant(montant),
                          style: const TextStyle(
                            color: Colors.blue,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Text(
                      deal.etat.name == 'enCours'
                          ? 'Type : Location directe'
                          : 'Type : Réservation',
                    ),

                    if (alertes.isNotEmpty) ...[
                      const SizedBox(height: 18),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.orange.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.orange.shade800,
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'Alertes à vérifier',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),

                            ...alertes.map(
                              (message) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '• $message',
                                  style: TextStyle(
                                    color: Colors.orange.shade900,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 4),

                            const Text(
                              'Ces alertes ne bloquent pas '
                              'automatiquement la création du Deal.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Modifier'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Confirmer'),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  Future<void> _preparerEtOfficialiser() async {
    if (!_formKey.currentState!.validate()) return;

    final client = _clientSelectionne;

    if (client == null) return;

    if (widget.vehicule.id == null ||
        client.id == null ||
        widget.utilisateur.id == null) {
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
      _afficherMessage('Votre compte utilisateur est inactif.', erreur: true);
      return;
    }

    try {
      // 1. Préparer le Deal sans l'enregistrer.
      final deal = _dealService.preparer(
        vehicule: widget.vehicule,
        client: client,
        debut: _debut,
        fin: _fin,
        utilisateurId: widget.utilisateur.id!,
        locationDirecte: _locationDirecte,
      );

      // 2. Récupérer les alertes non bloquantes.
      final alertes = _dealService.alertes(
        deal,
        client,
        pourLocation: _locationDirecte,
      );

      // 3. Afficher le récapitulatif et demander confirmation.
      final confirme = await _confirmerDeal(deal, client, alertes);

      if (!confirme || !mounted) return;

      setState(() {
        _isLoading = true;
      });

      // 4. Enregistrer le Deal.
      // La disponibilité est revérifiée dans la transaction.
      final dealEnregistre = await _dealService.officialiser(deal);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Contrat ${dealEnregistre.id} créé avec succès.'),
          backgroundColor: Colors.green,
        ),
      );

      // Retourner le Deal enregistré à la page précédente.
      Navigator.of(context).pop(dealEnregistre);
    } on ChevauchementException catch (e) {
      _afficherMessage(e.toString(), erreur: true);
    } on TransitionInterditeException catch (e) {
      _afficherMessage(e.toString(), erreur: true);
    } on PermissionRefuseeException catch (e) {
      _afficherMessage(e.toString(), erreur: true);
    } on ArgumentError catch (e) {
      _afficherMessage(
        e.message?.toString() ?? 'Vérifiez les données saisies.',
        erreur: true,
      );
    } catch (e) {
      _afficherMessage(
        'Erreur lors de la création du contrat : $e',
        erreur: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _afficherMessage(String message, {bool erreur = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: erreur ? Colors.red : Colors.green,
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
                Icon(Icons.directions_car, color: Colors.blue),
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
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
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
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
      body: SafeArea(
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
                  style: TextStyle(color: Colors.grey.shade600),
                ),

                const SizedBox(height: 22),

                _buildVehicleInfo(),

                const SizedBox(height: 22),

                const Text(
                  'Client',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 12),

                _buildClientSelector(),

                const SizedBox(height: 24),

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

                const SizedBox(height: 16),

                Card(
                  color: Colors.blue.shade50,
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
                            color: Colors.blue,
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
                    onPressed: _isLoading ? null : _preparerEtOfficialiser,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: Text(
                      _isLoading
                          ? 'Enregistrement...'
                          : 'Préparer et confirmer le contrat',
                    ),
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
