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

  /// Recherche un utilisateur par son nom d'utilisateur.
  Future<Utilisateur?> lireParNom(String nomUtilisateur) async {
    final r = await (await _db).query(
      'utilisateur',
      where: 'nom_utilisateur = ?',
      whereArgs: [nomUtilisateur],
    );

    return r.isEmpty ? null : Utilisateur.fromMap(r.first);
  }

  Future<List<Utilisateur>> lireTous() async {
    final r = await (await _db).query('utilisateur');
    return r.map(Utilisateur.fromMap).toList();
  }

  /// Vérifie si aucun utilisateur n'existe encore.
  Future<bool> estVide() async {
    final r = await (await _db).query(
      'utilisateur',
      columns: ['id'],
      limit: 1,
    );

    return r.isEmpty;
  }

  /// Crée le premier administrateur, uniquement si la table est vide.
  Future<int> insererPremierAdmin(Utilisateur utilisateur) async {
    if (!utilisateur.estAdmin) {
      throw ArgumentError('Le premier utilisateur doit être un administrateur.');
    }

    final db = await _db;

    return db.transaction((txn) async {
      final existants = await txn.query(
        'utilisateur',
        columns: ['id'],
        limit: 1,
      );

      if (existants.isNotEmpty) {
        throw StateError('Le compte initial a déjà été créé.');
      }

      return txn.insert(
        'utilisateur',
        utilisateur.toMap()..remove('id'),
      );
    });
  }

  Future<void> modifier(Utilisateur u) async {
    await (await _db).update(
      'utilisateur',
      u.toMap(),
      where: 'id = ?',
      whereArgs: [u.id],
    );
  }
}