import 'package:sqflite/sqflite.dart';
import '../models/deal.dart';
import 'database_helper.dart';

class DealRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<int> inserer(Deal d) async =>
      (await _db).insert('deal', d.toMap()..remove('id'));

  Future<Deal?> lireParId(int id) async {
    final r =
        await (await _db).query('deal', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : Deal.fromMap(r.first);
  }

  Future<List<Deal>> lireTous() async {
    final r = await (await _db).query('deal', orderBy: 'date_debut DESC');
    return r.map(Deal.fromMap).toList();
  }

  Future<List<Deal>> lireParVehicule(int vehiculeId) async {
    final r = await (await _db).query('deal',
        where: 'vehicule_id = ?', whereArgs: [vehiculeId]);
    return r.map(Deal.fromMap).toList();
  }

  Future<List<Deal>> lireParClient(int clientId) async {
    final r = await (await _db)
        .query('deal', where: 'client_id = ?', whereArgs: [clientId]);
    return r.map(Deal.fromMap).toList();
  }

  Future<void> modifier(Deal d) async => (await _db)
      .update('deal', d.toMap(), where: 'id = ?', whereArgs: [d.id]);
}