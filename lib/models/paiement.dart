import 'enums.dart';
import 'outils_db.dart';

class Paiement {
  final int? id;
  final int dealId, enregistrePar;
  final double montant;
  final DateTime date;
  final ModePaiement mode;
  final bool annule;
  final int? annulePar;
  final DateTime? annuleLe;

  Paiement({
    this.id,
    required this.dealId,
    required this.enregistrePar,
    required this.montant,
    required this.date,
    required this.mode,
    this.annule = false,
    this.annulePar,
    this.annuleLe,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'deal_id': dealId,
        'enregistre_par': enregistrePar,
        'montant': montant,
        'date': dateVersDb(date),
        'mode': modeVersDb(mode),
        'annule': annule ? 1 : 0,
        'annule_par': annulePar,
        'annule_le': dateVersDb(annuleLe),
      };

  factory Paiement.fromMap(Map<String, Object?> m) => Paiement(
        id: m['id'] as int?,
        dealId: m['deal_id'] as int,
        enregistrePar: m['enregistre_par'] as int,
        montant: (m['montant'] as num).toDouble(),
        date: dateDepuisDb(m['date'])!,
        mode: modeDepuisDb(m['mode'] as String),
        annule: m['annule'] == 1,
        annulePar: m['annule_par'] as int?,
        annuleLe: dateDepuisDb(m['annule_le']),
      );
}