import 'package:material_ui/material_ui.dart';
import 'package:nyx_erp_location/ui/nyx_theme.dart';
import 'package:nyx_erp_location/ui/nyx_layout.dart';

import '../../models/deal.dart';
import '../../models/enums.dart';
import '../../models/utilisateur.dart';
import '../../models/vehicule.dart';
import '../../models/vehicule_statut.dart';
import '../../screens/liste_deals_screen_reel.dart';
import '../../services/disponibilite_service.dart';
import '../../services/tarification_service.dart';
import 'clients/client_list_page.dart';
import 'vehicules/vehicule_list_page.dart';
import 'creation_deal_page.dart';

class AccueilPage extends StatefulWidget {
  const AccueilPage({super.key, required this.utilisateur});

  final Utilisateur utilisateur;

  @override
  State<AccueilPage> createState() => _AccueilPageState();
}

class _AccueilPageState extends State<AccueilPage> {
  final DisponibiliteService _disponibiliteService =
      DisponibiliteService();

  final TarificationService _tarificationService =
      TarificationService();

  late DateTime _debut;
  late DateTime _fin;

  late Future<List<VehiculeStatut>> _vehiculesFuture;

  int? _selectedVehicleId;
  bool _rechercheEffectuee = true;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();

    _debut = DateTime(
      now.year,
      now.month,
      now.day,
      9,
    );

    _fin = _debut.add(const Duration(days: 1));

    _vehiculesFuture = _chargerVehicules();
  }

  Future<List<VehiculeStatut>> _chargerVehicules() {
    return _disponibiliteService.vehiculesPourPeriode(
      _debut,
      _fin,
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String _formatDateHeure(DateTime date) {
    final heure = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '${_formatDate(date)} $heure:$minute';
  }

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: NyxColors.errorToast,
      ),
    );
  }

  Future<void> _choisirDebut() async {
    final today = DateTime.now();
    final minimumDate = DateTime(
      today.year,
      today.month,
      today.day,
    );

    final picked = await showDatePicker(
      context: context,
      initialDate: _debut.isBefore(minimumDate)
          ? minimumDate
          : _debut,
      firstDate: minimumDate,
      lastDate: DateTime(2100),
      helpText: 'Choisir la date de début',
      cancelText: 'Annuler',
      confirmText: 'Confirmer',
    );

    if (picked == null || !mounted) return;

    final nouveauDebut = DateTime(
      picked.year,
      picked.month,
      picked.day,
      _debut.hour,
      _debut.minute,
    );

    setState(() {
      _debut = nouveauDebut;

      if (!_fin.isAfter(_debut)) {
        _fin = _debut.add(const Duration(hours: 1));
      }

      _selectedVehicleId = null;
      _rechercheEffectuee = false;
    });
  }

  Future<void> _choisirFin() async {
    final minimumDate = DateTime(
      _debut.year,
      _debut.month,
      _debut.day,
    );

    final picked = await showDatePicker(
      context: context,
      initialDate: _fin.isBefore(minimumDate)
          ? minimumDate
          : _fin,
      firstDate: minimumDate,
      lastDate: DateTime(2100),
      helpText: 'Choisir la date de retour',
      cancelText: 'Annuler',
      confirmText: 'Confirmer',
    );

    if (picked == null || !mounted) return;

    final nouvelleFin = DateTime(
      picked.year,
      picked.month,
      picked.day,
      _fin.hour,
      _fin.minute,
    );

    if (!nouvelleFin.isAfter(_debut)) {
      _afficherMessage(
        'La date de retour doit être après le début de location.',
      );
      return;
    }

    setState(() {
      _fin = nouvelleFin;
      _selectedVehicleId = null;
      _rechercheEffectuee = false;
    });
  }

  Future<void> _choisirHeureDebut() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_debut),
      helpText: 'Choisir l’heure de début',
      cancelText: 'Annuler',
      confirmText: 'Confirmer',
    );

    if (picked == null || !mounted) return;

    final nouveauDebut = DateTime(
      _debut.year,
      _debut.month,
      _debut.day,
      picked.hour,
      picked.minute,
    );

    if (!_fin.isAfter(nouveauDebut)) {
      _afficherMessage(
        'L’heure de début doit être avant le retour.',
      );
      return;
    }

    setState(() {
      _debut = nouveauDebut;
      _selectedVehicleId = null;
      _rechercheEffectuee = false;
    });
  }

  Future<void> _choisirHeureFin() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_fin),
      helpText: 'Choisir l’heure de retour',
      cancelText: 'Annuler',
      confirmText: 'Confirmer',
    );

    if (picked == null || !mounted) return;

    final nouvelleFin = DateTime(
      _fin.year,
      _fin.month,
      _fin.day,
      picked.hour,
      picked.minute,
    );

    if (!nouvelleFin.isAfter(_debut)) {
      _afficherMessage(
        'L’heure de retour doit être après le début.',
      );
      return;
    }

    setState(() {
      _fin = nouvelleFin;
      _selectedVehicleId = null;
      _rechercheEffectuee = false;
    });
  }

  void _actualiser() {
    if (!_fin.isAfter(_debut)) {
      _afficherMessage(
        'La période de location est invalide.',
      );
      return;
    }

    setState(() {
      _selectedVehicleId = null;
      _rechercheEffectuee = true;
      _vehiculesFuture = _chargerVehicules();
    });
  }

  Future<void> _ouvrirClients() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const ClientListPage(),
      ),
    );
  }

  Future<void> _ouvrirVehicules() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => const VehiculeListPage(),
      ),
    );

    if (!mounted) return;

    _actualiser();
  }

  Future<void> _ouvrirCreationDeal(Vehicule vehicule) async {
    final dealEnregistre = await Navigator.push<Deal>(
      context,
      MaterialPageRoute(
        builder: (context) => CreationDealPage(
          vehicule: vehicule,
          utilisateur: widget.utilisateur,
          debut: _debut,
          fin: _fin,
        ),
      ),
    );

    if (!mounted || dealEnregistre == null) return;

    _actualiser();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Contrat créé avec succès.'),
        backgroundColor: NyxColors.successToast,
      ),
    );
  }

  Future<void> _ouvrirListeDeals() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ListeDealsScreenReel(
          utilisateur: widget.utilisateur,
        ),
      ),
    );

    if (!mounted) return;

    _actualiser();
  }

  String _statutLabel(StatutVehicule statut) {
    switch (statut) {
      case StatutVehicule.disponible:
        return 'Disponible';
      case StatutVehicule.reserve:
        return 'Réservé';
      case StatutVehicule.loue:
        return 'En location';
      case StatutVehicule.indisponible:
        return 'Indisponible';
    }
  }

  Color _statutColor(StatutVehicule statut) {
    switch (statut) {
      case StatutVehicule.disponible:
        return NyxColors.green;
      case StatutVehicule.reserve:
        return NyxColors.amber;
      case StatutVehicule.loue:
        return NyxColors.red;
      case StatutVehicule.indisponible:
        return NyxColors.muted;
    }
  }

  Widget _buildDateSelector({
    required String label,
    required DateTime date,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(
            vertical: 14,
            horizontal: 8,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: NyxColors.muted),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    icon == Icons.access_time
                        ? TimeOfDay.fromDateTime(date).format(context)
                        : _formatDate(date),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statistique({
    required IconData icon,
    required String label,
    required int nombre,
    required Color couleur,
    required Color fond,
  }) {
    return NyxPanel(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: fond,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: couleur, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$nombre', style: TextStyle(
                  color: couleur, fontSize: 26, fontWeight: FontWeight.bold,
                )),
                Text(label, style: const TextStyle(
                  fontSize: 13, color: NyxColors.muted,
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _indicateurs(int total, int disponibles) {
    final cartes = <Widget>[
      _statistique(icon: Icons.directions_car_rounded, label: 'Flotte totale',
        nombre: total, couleur: NyxColors.accent, fond: NyxColors.selected),
      _statistique(icon: Icons.check_circle_outline, label: 'Disponibles',
        nombre: disponibles, couleur: NyxColors.green, fond: NyxColors.greenSurface),
      _statistique(icon: Icons.event_busy, label: 'Non disponibles',
        nombre: total - disponibles, couleur: NyxColors.amber, fond: NyxColors.amberSurface),
    ];
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth >= 680
          ? Row(children: [
              for (var i = 0; i < cartes.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: cartes[i]),
              ],
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < cartes.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                cartes[i],
              ],
            ]),
    );
  }

  Widget _buildVehicleCard(VehiculeStatut item) {
    final vehicule = item.vehicule;

    final selected = vehicule.id != null &&
        vehicule.id == _selectedVehicleId;

    final available = item.estDisponible && vehicule.id != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      color: selected ? NyxColors.selected : NyxColors.surface,
      child: InkWell(
        onTap: available
            ? () {
                setState(() {
                  _selectedVehicleId = vehicule.id;
                });
              }
            : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                height: 58,
                width: 58,
                decoration: BoxDecoration(
                  color: NyxColors.raised,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.directions_car_rounded,
                  size: 32,
                  color: NyxColors.accent,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${vehicule.marque} ${vehicule.modele}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      vehicule.immatriculation,
                      style: TextStyle(
                        color: NyxColors.muted,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${vehicule.tarifJournalier.toStringAsFixed(2)} DH / jour',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _statutColor(item.statut)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _statutLabel(item.statut),
                      style: TextStyle(
                        color: _statutColor(item.statut),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (selected)
                    const Icon(Icons.check_circle, color: NyxColors.accent)
                  else if (available)
                    const Text('Sélectionner', style: TextStyle(
                      color: NyxColors.accent, fontWeight: FontWeight.w600,
                    ))
                  else
                    const Icon(
                      Icons.lock_outline,
                      color: NyxColors.muted,
                      size: 19,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedVehicle(
    List<VehiculeStatut> vehicules,
  ) {
    VehiculeStatut? selected;

    for (final item in vehicules) {
      if (item.vehicule.id == _selectedVehicleId) {
        selected = item;
        break;
      }
    }

    if (selected == null || !selected.estDisponible) {
      return const SizedBox.shrink();
    }

    final vehicule = selected.vehicule;

    final montant = _tarificationService.calculerMontant(
      vehicule.tarifJournalier,
      _debut,
      _fin,
    );

    return Card(
      color: NyxColors.raised,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.check_circle, color: NyxColors.green),
                SizedBox(width: 8),
                Text(
                  'Véhicule sélectionné',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${vehicule.marque} ${vehicule.modele}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Du ${_formatDateHeure(_debut)} '
              'au ${_formatDateHeure(_fin)}',
            ),
            const SizedBox(height: 12),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Montant estimé :',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${montant.toStringAsFixed(2)} DH',
                  style: const TextStyle(
                    fontSize: 18,
                    color: NyxColors.accent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Estimation provisoire, hors frais supplémentaires.',
              style: TextStyle(fontSize: 11, color: NyxColors.muted),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _ouvrirCreationDeal(vehicule),
                icon: const Icon(Icons.description_outlined),
                label: const Text('Créer un contrat'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: NyxColors.action,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleList() {
    if (!_rechercheEffectuee) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(
                Icons.search,
                size: 42,
                color: NyxColors.accent,
              ),
              const SizedBox(height: 10),
              const Text(
                'Période modifiée',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Appuyez sur Rechercher pour consulter '
                'les disponibilités.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: NyxColors.muted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return FutureBuilder<List<VehiculeStatut>>(
      future: _vehiculesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(40),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.error_outline, size: 45, color: NyxColors.red),
                  const SizedBox(height: 10),
                  const Text(
                    'Impossible de charger les véhicules.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton.icon(
                    onPressed: _actualiser,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          );
        }

        final vehicules = snapshot.data ?? [];

        if (vehicules.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(30),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.directions_car_outlined,
                    size: 50,
                    color: NyxColors.muted,
                  ),
                  SizedBox(height: 12),
                  Text('Aucun véhicule dans la base.'),
                ],
              ),
            ),
          );
        }

        final disponibles =
            vehicules.where((v) => v.estDisponible).length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _indicateurs(vehicules.length, disponibles),
            const SizedBox(height: 22),
            const Text('Parc automobile', style: TextStyle(
              fontSize: 19, fontWeight: FontWeight.bold,
            )),
            const SizedBox(height: 10),
            ...vehicules.map(_buildVehicleCard),
            if (_selectedVehicleId != null) ...[
              const SizedBox(height: 12),
              _buildSelectedVehicle(vehicules),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(fit: BoxFit.scaleDown, child: Text('NYX ERP Location')),
        actions: [
          IconButton(
            tooltip: 'Gestion des clients',
            onPressed: _ouvrirClients,
            icon: const Icon(Icons.people_alt_outlined),
          ),
          IconButton(
            tooltip: 'Gestion des véhicules',
            onPressed: _ouvrirVehicules,
            icon: const Icon(Icons.directions_car_outlined),
          ),
          if (MediaQuery.sizeOf(context).width < 680)
            IconButton(
              tooltip: 'Liste des Deals',
              onPressed: _ouvrirListeDeals,
              icon: const Icon(Icons.list_alt),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: FilledButton.icon(
                onPressed: _ouvrirListeDeals,
                icon: const Icon(Icons.list_alt),
                label: const Text('Liste des Deals'),
                style: FilledButton.styleFrom(
                  backgroundColor: NyxColors.action,
                  foregroundColor: NyxColors.onAction,
                ),
              ),
            ),
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _actualiser,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: NyxBackdrop(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    NyxWelcome(
                      greeting: 'Bonjour ${widget.utilisateur.nomComplet}',
                      role: widget.utilisateur.estAdmin
                          ? 'Espace Administrateur'
                          : 'Espace Employé',
                    ),
                    const SizedBox(height: 20),
                    NyxPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Disponibilité des véhicules',
                            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Choisissez la période de location pour consulter '
                            'les véhicules disponibles.',
                            style: TextStyle(color: NyxColors.muted, fontSize: 13),
                          ),
                          const SizedBox(height: 18),
                          // Date et heure de début
                          Row(
                            children: [
                              _buildDateSelector(
                                label: 'Début',
                                date: _debut,
                                icon: Icons.calendar_month,
                                onPressed: _choisirDebut,
                              ),
                              const SizedBox(width: 12),
                              _buildDateSelector(
                                label: 'Heure début',
                                date: _debut,
                                icon: Icons.access_time,
                                onPressed: _choisirHeureDebut,
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Date et heure de retour
                          Row(
                            children: [
                              _buildDateSelector(
                                label: 'Retour',
                                date: _fin,
                                icon: Icons.calendar_month,
                                onPressed: _choisirFin,
                              ),
                              const SizedBox(width: 12),
                              _buildDateSelector(
                                label: 'Heure retour',
                                date: _fin,
                                icon: Icons.access_time,
                                onPressed: _choisirHeureFin,
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Bouton de recherche
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _actualiser,
                              icon: const Icon(Icons.search),
                              label: const Text('Rechercher'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 15),
                                backgroundColor: NyxColors.action,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    _buildVehicleList(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
