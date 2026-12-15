import 'package:sqflite/sqflite.dart';
import '../models/paiement.dart';
import 'database_helper.dart';

class PaiementRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<int> inserer(Paiement p) async =>
      (await _db).insert('paiement', p.toMap()..remove('id'));

  Future<Paiement?> lireParId(int id) async {
    final r = await (await _db)
        .query('paiement', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : Paiement.fromMap(r.first);
  }

  /// Tous les paiements d'un Deal (annulés compris).
  Future<List<Paiement>> lireParDeal(int dealId) async {
    final r = await (await _db).query('paiement',
        where: 'deal_id = ?', whereArgs: [dealId], orderBy: 'date');
    return r.map(Paiement.fromMap).toList();
  }

  Future<void> modifier(Paiement p) async => (await _db)
      .update('paiement', p.toMap(), where: 'id = ?', whereArgs: [p.id]);
}