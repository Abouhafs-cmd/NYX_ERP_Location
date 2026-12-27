import 'package:sqflite/sqflite.dart';

class PaiementService {
  final Database db;
  final Future<bool> Function(int) peutGererPaiements;

  PaiementService(this.db, {required this.peutGererPaiements});

  /// Enregistre un paiement après vérification de la permission P2.
  /// Utilise la transaction du Deal lorsqu'elle est fournie.
  Future<void> enregistrer(
    int dealId,
    double montant,
    String mode,
    int userId, {
    Transaction? transaction,
  }) async {
    verifierMontant(montant);

    // Vérifier les droits avant tout enregistrement.
    await verifierPermission(userId);

    final DatabaseExecutor executor = transaction ?? db;

    final deal = await executor.query(
      'deal',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [dealId],
      limit: 1,
    );

    if (deal.isEmpty) {
      throw StateError('Deal introuvable');
    }

    await executor.insert('paiement', {
      'deal_id': dealId,
      'enregistre_par': userId,
      'montant': montant,
      'date': DateTime.now().toIso8601String(),
      'mode': normaliserMode(mode),
      'annule': 0,
    });
  }

  Future<void> annuler(int paiementId, int userId) async {
    await verifierPermission(userId);

    final nb = await db.update(
      'paiement',
      {
        'annule': 1,
        'annule_par': userId,
        'annule_le': DateTime.now().toIso8601String(),
      },
      where: 'id = ? AND annule = 0',
      whereArgs: [paiementId],
    );

    if (nb == 0) {
      throw StateError('Paiement introuvable ou déjà annulé');
    }
  }

  Future<void> modifier(
    int paiementId,
    double montant,
    String mode,
    int userId,
  ) async {
    await verifierPermission(userId);
    verifierMontant(montant);

    final nb = await db.update(
      'paiement',
      {'montant': montant, 'mode': normaliserMode(mode)},
      where: 'id = ? AND annule = 0',
      whereArgs: [paiementId],
    );

    if (nb == 0) {
      throw StateError('Paiement introuvable ou annulé');
    }
  }

  Future<double> totalPaye(int dealId) async {
    final resultat = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(montant), 0) AS total
      FROM paiement
      WHERE deal_id = ? AND annule = 0
      ''',
      [dealId],
    );

    return (resultat.first['total'] as num).toDouble();
  }

  Future<double> solde(int dealId) async {
    final resultat = await db.rawQuery(
      '''
      SELECT d.montant_total + d.frais_supplementaires
        - COALESCE(
          (SELECT SUM(p.montant)
           FROM paiement p
           WHERE p.deal_id = d.id AND p.annule = 0),
          0
        ) AS solde
      FROM deal d
      WHERE d.id = ?
      ''',
      [dealId],
    );

    if (resultat.isEmpty) {
      throw StateError('Deal introuvable');
    }

    return (resultat.first['solde'] as num).toDouble();
  }

  Future<List<Map<String, Object?>>> historique(int dealId) {
    return db.query(
      'paiement',
      where: 'deal_id = ?',
      whereArgs: [dealId],
      orderBy: 'date DESC, id DESC',
    );
  }

  void verifierMontant(double montant) {
    if (!montant.isFinite || montant <= 0) {
      throw ArgumentError('Montant invalide');
    }
  }

  String normaliserMode(String mode) {
    final valeur = mode.trim().toLowerCase();

    if (valeur == 'espèces' || valeur == 'especes') {
      return 'ESPECES';
    }

    if (valeur == 'carte') {
      return 'CARTE';
    }

    throw ArgumentError('Mode de paiement invalide');
  }

  Future<void> verifierPermission(int userId) async {
    final autorise = await peutGererPaiements(userId);

    if (!autorise) {
      throw StateError('Permission P2 requise');
    }
  }
}
