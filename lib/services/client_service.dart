import '../database/client_repository.dart';
import '../models/client.dart';
import 'exceptions.dart';

class ClientService {
  ClientService({ClientRepository? repository})
      : _repository = repository ?? ClientRepository();

  final ClientRepository _repository;

  Future<int> creer(Client c) async {
    final cin = c.cin.trim().toUpperCase();

    if (c.nom.trim().isEmpty ||
        c.prenom.trim().isEmpty ||
        cin.isEmpty ||
        c.telephone.trim().isEmpty ||
        c.numeroPermis.trim().isEmpty) {
      throw ArgumentError('Veuillez remplir les champs obligatoires.');
    }

    final existant = await _repository.lireParCin(cin);
    if (existant != null) {
      throw CinExistantException();
    }

    final client = Client(
      nom: c.nom.trim(),
      prenom: c.prenom.trim(),
      dateNaissance: c.dateNaissance,
      cin: cin,
      telephone: c.telephone.trim(),
      adresse: c.adresse?.trim(),
      numeroPermis: c.numeroPermis.trim(),
      expirationPermis: c.expirationPermis,
      archive: c.archive,
    );

    try {
      return await _repository.inserer(client);
    } catch (e) {
      if (e.toString().contains('UNIQUE constraint failed: client.cin')) {
        throw CinExistantException();
      }
      rethrow;
    }
  }

  Future<List<Client>> rechercher(String texte) async {
    final clients = await _repository.lireTous();
    final recherche = texte.trim().toLowerCase();

    if (recherche.isEmpty) return clients;

    return clients.where((client) {
      final nomComplet = '${client.nom} ${client.prenom}'.toLowerCase();

      return nomComplet.contains(recherche) ||
          client.cin.toLowerCase().contains(recherche) ||
          client.telephone.toLowerCase().contains(recherche);
    }).toList();
  }
}
