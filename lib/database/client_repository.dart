import 'package:sqflite/sqflite.dart';
import '../models/client.dart';
import 'database_helper.dart';

class ClientRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<int> inserer(Client c) async =>
      (await _db).insert('client', c.toMap()..remove('id'));

  Future<Client?> lireParId(int id) async {
    final r = await (await _db)
        .query('client', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : Client.fromMap(r.first);
  }

  /// Sert à vérifier l'unicité du CIN (RG-04).
  Future<Client?> lireParCin(String cin) async {
    final r = await (await _db)
        .query('client', where: 'cin = ?', whereArgs: [cin]);
    return r.isEmpty ? null : Client.fromMap(r.first);
  }

  Future<List<Client>> lireTous() async {
    final r = await (await _db).query('client', where: 'archive = 0');
    return r.map(Client.fromMap).toList();
  }

  Future<void> modifier(Client c) async => (await _db)
      .update('client', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
}