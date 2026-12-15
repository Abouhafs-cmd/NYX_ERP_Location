import 'enums.dart';

class Utilisateur {
  final int? id;
  final String nomUtilisateur, motDePasseHash, nomComplet;
  final Role role;
  final bool actif, p1Montants, p2Paiements, p3Archiver, p4AnnulerDeal;

  Utilisateur({
    this.id,
    required this.nomUtilisateur,
    required this.motDePasseHash,
    required this.nomComplet,
    required this.role,
    this.actif = true,
    this.p1Montants = false,
    this.p2Paiements = false,
    this.p3Archiver = false,
    this.p4AnnulerDeal = false,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'nom_utilisateur': nomUtilisateur,
        'mot_de_passe_hash': motDePasseHash,
        'nom_complet': nomComplet,
        'role': roleVersDb(role),
        'actif': actif ? 1 : 0,
        'p1_montants': p1Montants ? 1 : 0,
        'p2_paiements': p2Paiements ? 1 : 0,
        'p3_archiver': p3Archiver ? 1 : 0,
        'p4_annuler_deal': p4AnnulerDeal ? 1 : 0,
      };

  factory Utilisateur.fromMap(Map<String, Object?> m) => Utilisateur(
        id: m['id'] as int?,
        nomUtilisateur: m['nom_utilisateur'] as String,
        motDePasseHash: m['mot_de_passe_hash'] as String,
        nomComplet: m['nom_complet'] as String,
        role: roleDepuisDb(m['role'] as String),
        actif: m['actif'] == 1,
        p1Montants: m['p1_montants'] == 1,
        p2Paiements: m['p2_paiements'] == 1,
        p3Archiver: m['p3_archiver'] == 1,
        p4AnnulerDeal: m['p4_annuler_deal'] == 1,
      );

  bool get estAdmin => role == Role.admin;
}