import 'package:sqflite/sqflite.dart';

import 'exceptions.dart';
import 'paiement_service.dart';

typedef HistoriquePaiements = ({
  List<Map<String, Object?>> paiements,
  double solde,
  bool peutAnnuler,
});

class HistoriquePaiementsService {
  HistoriquePaiementsService(this._db);

  final Database _db;
  late final _paiements = PaiementService(
    _db,
    peutGererPaiements: (utilisateurId) async =>
        (await _lireDroitGestion(utilisateurId)) ?? false,
  );

  Future<HistoriquePaiements> consulter(int dealId, int utilisateurId) async {
    final peutAnnuler = await _lireDroitGestion(utilisateurId);
    if (peutAnnuler == null) throw PermissionRefuseeException();

    return (
      paiements: await _paiements.historique(dealId),
      solde: await _paiements.solde(dealId),
      peutAnnuler: peutAnnuler,
    );
  }

  Future<void> annuler(int paiementId, int utilisateurId) {
    return _paiements.annuler(paiementId, utilisateurId);
  }

  /// Un résultat nul indique que le compte est absent ou inactif.
  Future<bool?> _lireDroitGestion(int utilisateurId) async {
    final utilisateurs = await _db.query(
      'utilisateur',
      columns: ['role', 'p2_paiements'],
      where: 'id = ? AND actif = 1',
      whereArgs: [utilisateurId],
      limit: 1,
    );
    if (utilisateurs.isEmpty) return null;

    final utilisateur = utilisateurs.single;
    return utilisateur['role'] == 'ADMIN' || utilisateur['p2_paiements'] == 1;
  }
}
