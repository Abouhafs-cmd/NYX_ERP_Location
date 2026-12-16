import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';

class DisponibiliteService {
  /// Vrai si le véhicule peut être loué entre [debut] et [fin].
  ///
  /// [ignorerDealId] : à utiliser pour une prolongation, afin que le Deal
  /// lui-même ne bloque pas sa propre modification.
  /// [executor] : permet de réutiliser une transaction déjà ouverte
  /// (utile plus tard pour DealService).
  Future<bool> estDisponible(
    int vehiculeId,
    DateTime debut,
    DateTime fin, {
    int? ignorerDealId,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await DatabaseHelper.instance.database;

    // 1. Le véhicule existe-t-il, et n'est-il pas bloqué à la main ?
    final v = await db.query(
      'vehicule',
      columns: ['indisponible', 'archive'],
      where: 'id = ?',
      whereArgs: [vehiculeId],
    );
    if (v.isEmpty) return false;
    if (v.first['indisponible'] == 1 || v.first['archive'] == 1) return false;

    // 2. Y a-t-il un Deal Réservée ou En cours qui chevauche la période ?
    final args = <Object?>[
      vehiculeId,
      fin.toIso8601String(),
      debut.toIso8601String(),
    ];
    var sql = '''
      SELECT COUNT(*) AS n FROM deal
      WHERE vehicule_id = ?
        AND etat IN ('RESERVEE', 'EN_COURS')
        AND date_debut < ?
        AND date_fin > ?
    ''';
    if (ignorerDealId != null) {
      sql += ' AND id <> ?';
      args.add(ignorerDealId);
    }
    final r = await db.rawQuery(sql, args);
    return (Sqflite.firstIntValue(r) ?? 0) == 0;
  }
}