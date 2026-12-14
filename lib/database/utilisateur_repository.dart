import 'package:sqflite/sqflite.dart';
import '../models/utilisateur.dart';
import 'database_helper.dart';

class UtilisateurRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<int> inserer(Utilisateur u) async =>
      (await _db).insert('utilisateur', u.toMap()..remove('id'));

  Future<Utilisateur?> lireParId(int id) async {
    final r = await (await _db)
        .query('utilisateur', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : Utilisateur.fromMap(r.first);
  }

  /// Sert à la connexion (le membre 2 l'utilise).
  Future<Utilisateur?> lireParNom(String nomUtilisateur) async {
    final r = await (await _db).query('utilisateur',
        where: 'nom_utilisateur = ?', whereArgs: [nomUtilisateur]);
    return r.isEmpty ? null : Utilisateur.fromMap(r.first);
  }

  Future<List<Utilisateur>> lireTous() async {
    final r = await (await _db).query('utilisateur');
    return r.map(Utilisateur.fromMap).toList();
  }

  Future<void> modifier(Utilisateur u) async => (await _db)
      .update('utilisateur', u.toMap(), where: 'id = ?', whereArgs: [u.id]);
}
