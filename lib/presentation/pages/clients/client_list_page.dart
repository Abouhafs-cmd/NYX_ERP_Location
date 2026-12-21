
import 'package:material_ui/material_ui.dart';

import '../../../models/client.dart';
import '../../../services/client_service.dart';
import 'client_form_page.dart';

class ClientListPage extends StatefulWidget {
  const ClientListPage({super.key});

  @override
  State<ClientListPage> createState() => _ClientListPageState();
}

class _ClientListPageState extends State<ClientListPage> {
  final ClientService _service = ClientService();
  final TextEditingController _searchController =
      TextEditingController();

  late Future<List<Client>> _clientsFuture;

  @override
  void initState() {
    super.initState();
    _clientsFuture = _service.rechercher('');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _rechercher(String value) {
    setState(() {
      _clientsFuture = _service.rechercher(value);
    });
  }

  Future<void> _ajouterClient() async {
    final resultat = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const ClientFormPage(),
      ),
    );

    if (!mounted) return;

    if (resultat == true) {
      _rechercher(_searchController.text);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Client ajouté avec succès.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des clients'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ajouterClient,
        icon: const Icon(Icons.person_add),
        label: const Text('Ajouter'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: _rechercher,
              decoration: InputDecoration(
                hintText: 'Rechercher par nom, CIN ou téléphone',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    _searchController.clear();
                    _rechercher('');
                  },
                  icon: const Icon(Icons.clear),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Client>>(
                future: _clientsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Impossible de charger les clients.',
                      ),
                    );
                  }

                  final clients = snapshot.data ?? [];

                  if (clients.isEmpty) {
                    return const Center(
                      child: Text('Aucun client trouvé.'),
                    );
                  }

                  return ListView.separated(
                    itemCount: clients.length,
                    separatorBuilder: (_, _)  =>
                        const Divider(),
                    itemBuilder: (context, index) {
                      final client = clients[index];

                      return ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            client.nom.isNotEmpty
                                ? client.nom[0].toUpperCase()
                                : '?',
                          ),
                        ),
                        title: Text(
                          '${client.nom} ${client.prenom}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          'CIN : ${client.cin}\n'
                          'Téléphone : ${client.telephone}',
                        ),
                        isThreeLine: true,
                        trailing: const Icon(
                          Icons.person_outline,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

