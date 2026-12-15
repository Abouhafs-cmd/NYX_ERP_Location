import 'package:sqflite/sqflite.dart';
import '../models/vehicule.dart';
import 'database_helper.dart';

class VehiculeRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<int> inserer(Vehicule v) async =>
      (await _db).insert('vehicule', v.toMap()..remove('id'));

  Future<Vehicule?> lireParId(int id) async {
    final r = await (await _db)
        .query('vehicule', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : Vehicule.fromMap(r.first);
  }

  Future<List<Vehicule>> lireTous() async {
    final r = await (await _db).query('vehicule', where: 'archive = 0');
    return r.map(Vehicule.fromMap).toList();
  }

  Future<void> modifier(Vehicule v) async => (await _db)
      .update('vehicule', v.toMap(), where: 'id = ?', whereArgs: [v.id]);
}