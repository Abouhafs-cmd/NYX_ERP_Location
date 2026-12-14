import 'package:sqflite/sqflite.dart';

class PaiementService {
  final Database db;
  final Future<bool> Function(int) peutGererPaiements;

  PaiementService(this.db, {required this.peutGererPaiements});

  // Enregistrer un paiement
  Future<void> enregistrer(
    int dealId,
    double montant,
    String mode,
    int userId,
  ) async {
    verifierMontant(montant);

    final deal = await db.query('deals', where: 'id = ?', whereArgs: [dealId]);

    if (deal.isEmpty) {
      throw StateError('Deal introuvable');
    }

    await db.insert('paiements', {
      'deal_id': dealId,
      'montant': montant,
      'mode': normaliserMode(mode),
      'date_paiement': DateTime.now().toIso8601String(),
      'auteur_id': userId,
      'annule': 0,
    });
  }

  // Annuler un paiement sans le supprimer
  Future<void> annuler(int paiementId, int userId) async {
    await verifierPermission(userId);

    final nb = await db.update(
      'paiements',
      {
        'annule': 1,
        'annule_par': userId,
        'date_annulation': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND annule = 0',
      whereArgs: [paiementId],
    );

    if (nb == 0) {
      throw StateError('Paiement introuvable ou déjà annulé');
    }
  }

  // Modifier un paiement
  Future<void> modifier(
    int paiementId,
    double montant,
    String mode,
    int userId,
  ) async {
    await verifierPermission(userId);
    verifierMontant(montant);

    final nb = await db.update(
      'paiements',
      {
        'montant': montant,
        'mode': normaliserMode(mode),
        'modifie_par': userId,
        'date_modification': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND annule = 0',
      whereArgs: [paiementId],
    );

    if (nb == 0) {
      throw StateError('Paiement introuvable ou annulé');
    }
  }

  // Calculer le total payé
  Future<double> totalPaye(int dealId) async {
    final resultat = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(montant), 0) AS total
      FROM paiements
      WHERE deal_id = ? AND annule = 0
      ''',
      [dealId],
    );

    return (resultat.first['total'] as num).toDouble();
  }

  // Calculer le solde restant
  Future<double> solde(int dealId) async {
    final resultat = await db.rawQuery(
      '''
      SELECT d.montant + COALESCE(d.frais_supplementaires, 0)
        - COALESCE(
          (SELECT SUM(p.montant)
           FROM paiements p
           WHERE p.deal_id = d.id AND p.annule = 0),
          0
        ) AS solde
      FROM deals d
      WHERE d.id = ?
      ''',
      [dealId],
    );

    if (resultat.isEmpty) {
      throw StateError('Deal introuvable');
    }

    return (resultat.first['solde'] as num).toDouble();
  }

  // Afficher l'historique des paiements
  Future<List<Map<String, Object?>>> historique(int dealId) async {
    return db.query(
      'paiements',
      where: 'deal_id = ?',
      whereArgs: [dealId],
      orderBy: 'date_paiement DESC',
    );
  }

  // Vérifier le montant
  void verifierMontant(double montant) {
    if (!montant.isFinite || montant <= 0) {
      throw ArgumentError('Montant invalide');
    }
  }

  // Vérifier le mode de paiement
  String normaliserMode(String mode) {
    final valeur = mode.trim().toLowerCase();

    if (valeur == 'espèces' || valeur == 'especes') {
      return 'especes';
    }

    if (valeur == 'carte') {
      return 'carte';
    }

    throw ArgumentError('Mode de paiement invalide');
  }

  // Vérifier la permission P2
  Future<void> verifierPermission(int userId) async {
    final autorise = await peutGererPaiements(userId);

    if (!autorise) {
      throw StateError('Permission P2 requise');
    }
  }
}
