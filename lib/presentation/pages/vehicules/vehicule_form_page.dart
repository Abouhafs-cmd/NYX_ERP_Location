
import 'package:material_ui/material_ui.dart';

import '../../../models/vehicule.dart';
import '../../../services/vehicule_service.dart';

class VehiculeFormPage extends StatefulWidget {
  const VehiculeFormPage({super.key});

  @override
  State<VehiculeFormPage> createState() => _VehiculeFormPageState();
}

class _VehiculeFormPageState extends State<VehiculeFormPage> {
  final _formKey = GlobalKey<FormState>();
  final VehiculeService _service = VehiculeService();

  final _marqueController = TextEditingController();
  final _modeleController = TextEditingController();
  final _immatriculationController = TextEditingController();
  final _anneeController = TextEditingController();
  final _couleurController = TextEditingController();
  final _kilometrageController = TextEditingController(text: '0');
  final _tarifController = TextEditingController();

  bool _enregistrement = false;

  @override
  void dispose() {
    _marqueController.dispose();
    _modeleController.dispose();
    _immatriculationController.dispose();
    _anneeController.dispose();
    _couleurController.dispose();
    _kilometrageController.dispose();
    _tarifController.dispose();
    super.dispose();
  }

  Widget _champ({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: validator ??
            (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Ce champ est obligatoire.';
              }
              return null;
            },
      ),
    );
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;

    final annee = int.tryParse(_anneeController.text.trim());
    final kilometrage =
        int.tryParse(_kilometrageController.text.trim());
    final tarif = double.tryParse(
      _tarifController.text.trim().replaceAll(',', '.'),
    );

    if (annee == null ||
        annee < 1900 ||
        annee > DateTime.now().year + 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Année invalide.')),
      );
      return;
    }

    if (kilometrage == null || kilometrage < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kilométrage invalide.')),
      );
      return;
    }

    if (tarif == null || !tarif.isFinite || tarif < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tarif journalier invalide.')),
      );
      return;
    }

    setState(() => _enregistrement = true);

    try {
      await _service.creer(
        Vehicule(
          marque: _marqueController.text,
          modele: _modeleController.text,
          immatriculation: _immatriculationController.text,
          annee: annee,
          couleur: _couleurController.text.trim().isEmpty
              ? null
              : _couleurController.text.trim(),
          kilometrage: kilometrage,
          tarifJournalier: tarif,
        ),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Véhicule ajouté avec succès.'),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Invalid argument(s): ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _enregistrement = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajouter un véhicule'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _champ(
              label: 'Marque',
              controller: _marqueController,
            ),
            _champ(
              label: 'Modèle',
              controller: _modeleController,
            ),
            _champ(
              label: 'Immatriculation',
              controller: _immatriculationController,
            ),
            _champ(
              label: 'Année',
              controller: _anneeController,
              keyboardType: TextInputType.number,
            ),
            _champ(
              label: 'Couleur (facultatif)',
              controller: _couleurController,
              validator: (_) => null,
            ),
            _champ(
              label: 'Kilométrage',
              controller: _kilometrageController,
              keyboardType: TextInputType.number,
            ),
            _champ(
              label: 'Tarif journalier (DH)',
              controller: _tarifController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _enregistrement ? null : _enregistrer,
                icon: _enregistrement
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _enregistrement
                      ? 'Enregistrement...'
                      : 'Enregistrer',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
