class Vehicule {
  final int? id;
  final String marque, modele, immatriculation;
  final int annee, kilometrage;
  final String? couleur, photo;
  final double tarifJournalier;
  final bool indisponible, archive;

  Vehicule({
    this.id,
    required this.marque,
    required this.modele,
    required this.immatriculation,
    required this.annee,
    this.couleur,
    required this.tarifJournalier,
    this.kilometrage = 0,
    this.photo,
    this.indisponible = false,
    this.archive = false,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'marque': marque,
        'modele': modele,
        'immatriculation': immatriculation,
        'annee': annee,
        'couleur': couleur,
        'tarif_journalier': tarifJournalier,
        'kilometrage': kilometrage,
        'photo': photo,
        'indisponible': indisponible ? 1 : 0,
        'archive': archive ? 1 : 0,
      };

  factory Vehicule.fromMap(Map<String, Object?> m) => Vehicule(
        id: m['id'] as int?,
        marque: m['marque'] as String,
        modele: m['modele'] as String,
        immatriculation: m['immatriculation'] as String,
        annee: m['annee'] as int,
        couleur: m['couleur'] as String?,
        tarifJournalier: (m['tarif_journalier'] as num).toDouble(),
        kilometrage: m['kilometrage'] as int,
        photo: m['photo'] as String?,
        indisponible: m['indisponible'] == 1,
        archive: m['archive'] == 1,
      );
}