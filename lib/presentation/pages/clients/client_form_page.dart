
import 'package:material_ui/material_ui.dart';

import '../../../models/client.dart';
import '../../../services/client_service.dart';
import '../../../services/exceptions.dart';

class ClientFormPage extends StatefulWidget {
  const ClientFormPage({super.key});

  @override
  State<ClientFormPage> createState() => _ClientFormPageState();
}

class _ClientFormPageState extends State<ClientFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = ClientService();

  final _nom = TextEditingController();
  final _prenom = TextEditingController();
  final _cin = TextEditingController();
  final _telephone = TextEditingController();
  final _adresse = TextEditingController();
  final _permis = TextEditingController();

  DateTime? _dateNaissance;
  DateTime? _expirationPermis;
  bool _loading = false;

  @override
  void dispose() {
    _nom.dispose();
    _prenom.dispose();
    _cin.dispose();
    _telephone.dispose();
    _adresse.dispose();
    _permis.dispose();
    super.dispose();
  }

  Future<DateTime?> _choisirDate(DateTime initial) async {
    final maintenant = DateTime.now();

    return showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime(maintenant.year + 30),
      helpText: 'Choisir une date',
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Choisir une date';

    final jour = date.day.toString().padLeft(2, '0');
    final mois = date.month.toString().padLeft(2, '0');

    return '$jour/$mois/${date.year}';
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;

    if (_dateNaissance == null || _expirationPermis == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner les deux dates.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_dateNaissance!.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La date de naissance est invalide.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final client = Client(
        nom: _nom.text.trim(),
        prenom: _prenom.text.trim(),
        dateNaissance: _dateNaissance!,
        cin: _cin.text.trim().toUpperCase(),
        telephone: _telephone.text.trim(),
        adresse: _adresse.text.trim().isEmpty
            ? null
            : _adresse.text.trim(),
        numeroPermis: _permis.text.trim(),
        expirationPermis: _expirationPermis!,
      );

      await _service.creer(client);

      if (!mounted) return;
      Navigator.pop(context, true);
    } on CinExistantException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red,
        ),
      );
    } on ArgumentError catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message?.toString() ?? 'Données invalides.'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de l’enregistrement du client.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouveau client'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _champ(_nom, 'Nom', obligatoire: true),
              _champ(_prenom, 'Prénom', obligatoire: true),

              _champ(
                _cin,
                'CIN',
                obligatoire: true,
                majuscules: true,
              ),

              _champ(
                _telephone,
                'Téléphone',
                obligatoire: true,
                clavier: TextInputType.phone,
              ),

              _champ(_adresse, 'Adresse'),

              _champ(
                _permis,
                'Numéro de permis',
                obligatoire: true,
              ),

              const SizedBox(height: 16),

              _boutonDate(
                titre: 'Date de naissance',
                date: _dateNaissance,
                onPressed: () async {
                  final date = await _choisirDate(
                    DateTime(2000),
                  );
                  if (date != null) {
                    setState(() => _dateNaissance = date);
                  }
                },
              ),

              const SizedBox(height: 12),

              _boutonDate(
                titre: 'Expiration du permis',
                date: _expirationPermis,
                onPressed: () async {
                  final date = await _choisirDate(
                    DateTime.now(),
                  );
                  if (date != null) {
                    setState(() => _expirationPermis = date);
                  }
                },
              ),

              const SizedBox(height: 28),

              ElevatedButton.icon(
                onPressed: _loading ? null : _enregistrer,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _loading ? 'Enregistrement...' : 'Enregistrer',
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _champ(
    TextEditingController controller,
    String label, {
    bool obligatoire = false,
    bool majuscules = false,
    TextInputType clavier = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: clavier,
        textCapitalization: majuscules
            ? TextCapitalization.characters
            : TextCapitalization.words,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        validator: (value) {
          if (obligatoire &&
              (value == null || value.trim().isEmpty)) {
            return 'Ce champ est obligatoire.';
          }
          return null;
        },
      ),
    );
  }

  Widget _boutonDate({
    required String titre,
    required DateTime? date,
    required VoidCallback onPressed,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.calendar_month),
      label: Text('$titre : ${_formatDate(date)}'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.all(16),
      ),
    );
  }
}
