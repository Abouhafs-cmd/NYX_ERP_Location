import 'package:flutter/material.dart';
import 'package:nyx_erp_location/ui/nyx_theme.dart';
import 'package:nyx_erp_location/ui/nyx_layout.dart';
import 'package:intl/intl.dart';

import '../services/alerte_service.dart';
import '../services/exceptions.dart';

void main() {
  final maintenant = DateTime.now();

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RetourVehiculeScreen(
        vehicule: 'Dacia Logan',
        finPrevue: maintenant.subtract(const Duration(hours: 2, minutes: 15)),
        dateRetourInitiale: maintenant,
        soldeActuel: 400,
        peutSaisirFrais: true,
        simulation: true,
        onEnregistrer: (_) async {},
      ),
    ),
  );
}

class RetourSaisi {
  const RetourSaisi({
    required this.dateRetour,
    required this.kmRetour,
    this.note,
    this.fraisSupplementaires = 0,
  });

  final DateTime dateRetour;
  final int kmRetour;
  final String? note;
  final double fraisSupplementaires;
}

class RetourVehiculeScreen extends StatefulWidget {
  const RetourVehiculeScreen({
    super.key,
    required this.vehicule,
    required this.finPrevue,
    required this.soldeActuel,
    required this.peutSaisirFrais,
    required this.onEnregistrer,
    this.dateRetourInitiale,
    this.simulation = false,
  });

  final String vehicule;
  final DateTime finPrevue;
  final double soldeActuel;
  final bool peutSaisirFrais;
  final Future<void> Function(RetourSaisi retour) onEnregistrer;
  final DateTime? dateRetourInitiale;
  final bool simulation;

  @override
  State<RetourVehiculeScreen> createState() => _RetourVehiculeScreenState();
}

class _RetourVehiculeScreenState extends State<RetourVehiculeScreen> {
  final _formulaire = GlobalKey<FormState>();
  final _km = TextEditingController();
  final _note = TextEditingController();
  final _frais = TextEditingController();
  final _formatDate = DateFormat('dd/MM/yyyy HH:mm');

  late DateTime _dateRetour;
  bool _enCours = false;
  bool _enregistre = false;

  bool get _lectureSeule => _enCours || _enregistre;

  @override
  void initState() {
    super.initState();
    _dateRetour = (widget.dateRetourInitiale ?? DateTime.now()).toLocal();
  }

  @override
  void dispose() {
    _km.dispose();
    _note.dispose();
    _frais.dispose();
    super.dispose();
  }

  Future<void> _choisirDateHeure() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateRetour,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Date du retour',
    );

    if (!mounted || date == null) return;

    final heure = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateRetour),
      helpText: 'Heure du retour',
    );

    if (!mounted || heure == null) return;

    setState(() {
      _dateRetour = DateTime(
        date.year,
        date.month,
        date.day,
        heure.hour,
        heure.minute,
      );
    });
  }

  double? _lireFrais() {
    final texte = _frais.text.trim();

    if (!widget.peutSaisirFrais || texte.isEmpty) return 0.0;

    return double.tryParse(texte.replaceAll(',', '.'));
  }

  void _afficherMessage(String texte) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _enregistrerRetour() async {
    if (_lectureSeule || !_formulaire.currentState!.validate()) return;

    final note = _note.text.trim();
    final retour = RetourSaisi(
      dateRetour: _dateRetour,
      kmRetour: int.parse(_km.text.trim()),
      note: note.isEmpty ? null : note,
      fraisSupplementaires: _lireFrais()!,
    );

    setState(() => _enCours = true);

    try {
      await widget.onEnregistrer(retour);
      if (!mounted) return;

      setState(() => _enregistre = true);
      _afficherMessage(
        widget.simulation
            ? 'Simulation : retour confirmé.'
            : 'Retour enregistré.',
      );

      if (!widget.simulation && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    } on TransitionInterditeException {
      if (mounted) _afficherMessage('Le Deal doit être en cours.');
    } on PermissionRefuseeException {
      if (mounted) _afficherMessage('Permission refusée.');
    } catch (_) {
      if (mounted) _afficherMessage('Impossible d’enregistrer le retour.');
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final retard = AlerteService().dureeRetard(widget.finPrevue, _dateRetour);
    final retardAffiche = retard.inMinutes == 0
        ? 'moins d’une minute'
        : '${retard.inHours} h ${retard.inMinutes.remainder(60)} min';

    return Scaffold(
      appBar: AppBar(title: const Text('Retour du véhicule')),
      body: NyxBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: Form(
              key: _formulaire,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  NyxPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.directions_car_outlined),
                          title: Text(widget.vehicule),
                          subtitle: Text(
                            'Fin prévue : ${_formatDate.format(widget.finPrevue.toLocal())}',
                          ),
                        ),
                        ListTile(
                          title: Text(
                            'Solde restant : ${widget.soldeActuel.toStringAsFixed(2)} DH',
                            style: const TextStyle(color: NyxColors.accent, fontWeight: FontWeight.w700, fontSize: 18),
                          ),
                        ),
                        ListTile(
                          title: const Text('Date et heure du retour'),
                          subtitle: Text(_formatDate.format(_dateRetour)),
                          trailing: const Icon(Icons.edit_calendar),
                          onTap: _lectureSeule ? null : _choisirDateHeure,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (retard > Duration.zero)
                    Card(
                      color: NyxColors.amberSurface,
                      child: ListTile(
                        leading: const Icon(
                          Icons.warning_amber_rounded,
                          color: NyxColors.amber,
                        ),
                        title: Text('Retard : $retardAffiche'),
                      ),
                    ),
                  const SizedBox(height: 16),
                  const Text('Inspection du véhicule', style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: NyxColors.text,
                  )),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _km,
                    enabled: !_lectureSeule,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Kilométrage au retour (km)',
                      prefixIcon: Icon(Icons.speed),
                    ),
                    validator: (texte) {
                      final km = int.tryParse(texte?.trim() ?? '');
                      if (km == null || km < 0) {
                        return 'Saisissez un kilométrage entier positif ou nul.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _note,
                    enabled: !_lectureSeule,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Note d’inspection (facultative)',
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (widget.peutSaisirFrais) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _frais,
                      enabled: !_lectureSeule,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Frais supplémentaires (DH)',
                        prefixIcon: Icon(Icons.receipt_long_outlined),
                      ),
                      validator: (_) {
                        final frais = _lireFrais();
                        if (frais == null || !frais.isFinite || frais < 0) {
                          return 'Saisissez un montant positif ou nul.';
                        }
                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _lectureSeule ? null : _enregistrerRetour,
                    child: Text(
                      _enregistre
                          ? (widget.simulation
                                ? 'Simulation terminée'
                                : 'Retour enregistré')
                          : (_enCours
                                ? 'Enregistrement…'
                                : 'Enregistrer le retour'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
