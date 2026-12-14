import 'outils_db.dart';

class Client {
  final int? id;
  final String nom, prenom, cin, telephone, numeroPermis;
  final DateTime dateNaissance, expirationPermis;
  final String? adresse;
  final bool archive;

  Client({
    this.id,
    required this.nom,
    required this.prenom,
    required this.dateNaissance,
    required this.cin,
    required this.telephone,
    this.adresse,
    required this.numeroPermis,
    required this.expirationPermis,
    this.archive = false,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'nom': nom,
        'prenom': prenom,
        'date_naissance': dateVersDb(dateNaissance),
        'cin': cin,
        'telephone': telephone,
        'adresse': adresse,
        'numero_permis': numeroPermis,
        'expiration_permis': dateVersDb(expirationPermis),
        'archive': archive ? 1 : 0,
      };

  factory Client.fromMap(Map<String, Object?> m) => Client(
        id: m['id'] as int?,
        nom: m['nom'] as String,
        prenom: m['prenom'] as String,
        dateNaissance: dateDepuisDb(m['date_naissance'])!,
        cin: m['cin'] as String,
        telephone: m['telephone'] as String,
        adresse: m['adresse'] as String?,
        numeroPermis: m['numero_permis'] as String,
        expirationPermis: dateDepuisDb(m['expiration_permis'])!,
        archive: m['archive'] == 1,
      );
}
