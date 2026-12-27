
import 'package:material_ui/material_ui.dart';

import '../../../models/vehicule.dart';
import '../../../services/vehicule_service.dart';
import '../../../services/exceptions.dart';
import 'vehicule_form_page.dart';

class VehiculeListPage extends StatefulWidget {
  const VehiculeListPage({super.key});

  @override
  State<VehiculeListPage> createState() => _VehiculeListPageState();
}

class _VehiculeListPageState extends State<VehiculeListPage> {
  final VehiculeService _service = VehiculeService();

  final TextEditingController _rechercheController =
      TextEditingController();

  late Future<List<Vehicule>> _vehiculesFuture;

  String _recherche = '';
  final Set<int> _vehiculesEnModification = {};

  @override
  void initState() {
    super.initState();
    _vehiculesFuture = _service.lister();
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    super.dispose();
  }

  Future<void> _actualiser() async {
    setState(() {
      _vehiculesFuture = _service.lister();
    });

    await _vehiculesFuture;
  }

  Future<void> _ajouterVehicule() async {
    final resultat = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const VehiculeFormPage(),
      ),
    );

    if (!mounted) return;

    if (resultat == true) {
      await _actualiser();
    }
  }

  List<Vehicule> _filtrer(List<Vehicule> vehicules) {
    final recherche = _recherche.trim().toLowerCase();

    if (recherche.isEmpty) return vehicules;

    return vehicules.where((v) {
      return v.marque.toLowerCase().contains(recherche) ||
          v.modele.toLowerCase().contains(recherche) ||
          v.immatriculation.toLowerCase().contains(recherche);
    }).toList();
  }

  Future<bool> _confirmerReservation() async {
    final resultat = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirmation'),
          content: const Text(
            'Attention : ce véhicule possède une réservation. '
            'Voulez-vous quand même le marquer comme indisponible ?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Annuler'),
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
    );

    return resultat == true;
  }

  Future<void> _changerStatut(
    Vehicule vehicule,
    bool indisponible,
  ) async {
    final id = vehicule.id;

    if (id == null || _vehiculesEnModification.contains(id)) {
      return;
    }

    setState(() {
      _vehiculesEnModification.add(id);
    });

    try {
      String? avertissement = await _service.marquerIndisponible(
        id,
        indisponible,
      );

      if (!mounted) return;

      if (avertissement != null) {
        final confirme = await _confirmerReservation();

        if (!mounted) return;

        if (!confirme) return;

        avertissement = await _service.marquerIndisponible(
          id,
          true,
          confirmerReservation: true,
        );
      }

      if (!mounted) return;

      await _actualiser();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            indisponible
                ? 'Véhicule marqué comme indisponible.'
                : 'Véhicule marqué comme disponible.',
          ),
        ),
      );
    } on TransitionInterditeException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _vehiculesEnModification.remove(id);
        });
      }
    }
  }

  Widget _construireCarte(Vehicule v) {
    final indisponible = v.indisponible;
    final enModification =
        v.id != null && _vehiculesEnModification.contains(v.id);

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: const CircleAvatar(
          radius: 25,
          child: Icon(
            Icons.directions_car,
            size: 28,
          ),
        ),
        title: Text(
          '${v.marque} ${v.modele}',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Immatriculation : ${v.immatriculation}'),
              Text('Année : ${v.annee}'),
              Text(
                'Tarif : ${v.tarifJournalier.toStringAsFixed(2)} DH / jour',
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 10,
                    color: indisponible ? Colors.red : Colors.green,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    indisponible ? 'Indisponible' : 'Disponible',
                    style: TextStyle(
                      color: indisponible ? Colors.red : Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Changer le statut',
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        trailing: enModification
            ? const SizedBox(
                width: 25,
                height: 25,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Switch(
                value: !indisponible,
                activeThumbColor: Colors.green,
                onChanged: (disponible) {
                  _changerStatut(v, !disponible);
                },
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des véhicules'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _actualiser,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _ajouterVehicule,
        tooltip: 'Ajouter un véhicule',
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _rechercheController,
              decoration: InputDecoration(
                hintText:
                    'Rechercher par marque, modèle ou immatriculation',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _recherche.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _rechercheController.clear();
                          setState(() {
                            _recherche = '';
                          });
                        },
                      ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  _recherche = value;
                });
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Vehicule>>(
              future: _vehiculesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Erreur : ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                final vehicules = _filtrer(
                  snapshot.data ?? <Vehicule>[],
                );

                if (vehicules.isEmpty) {
                  return Center(
                    child: Text(
                      _recherche.isEmpty
                          ? 'Aucun véhicule enregistré.'
                          : 'Aucun véhicule trouvé.',
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _actualiser,
                  child: ListView.builder(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    itemCount: vehicules.length,
                    itemBuilder: (context, index) {
                      return _construireCarte(
                        vehicules[index],
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

