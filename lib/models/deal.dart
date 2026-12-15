import 'enums.dart';
import 'outils_db.dart';

class Deal {
  final int? id;
  final int vehiculeId, clientId, creePar;
  final int? retourPar;
  final DateTime dateCreation, dateDebut, dateFin, dateFinInitiale;
  final double tarifJournalier, montantTotal, fraisSupplementaires;
  final bool montantModifie;
  final int? montantModifiePar;
  final DateTime? montantModifieLe;
  final EtatDeal etat;
  final bool permisIgnore;
  final DateTime? dateRetourReelle;
  final int? kmRetour;
  final String? noteRetour;

  Deal({
    this.id,
    required this.vehiculeId,
    required this.clientId,
    required this.creePar,
    this.retourPar,
    required this.dateCreation,
    required this.dateDebut,
    required this.dateFin,
    required this.dateFinInitiale,
    required this.tarifJournalier,
    required this.montantTotal,
    this.montantModifie = false,
    this.montantModifiePar,
    this.montantModifieLe,
    this.fraisSupplementaires = 0,
    required this.etat,
    this.permisIgnore = false,
    this.dateRetourReelle,
    this.kmRetour,
    this.noteRetour,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'vehicule_id': vehiculeId,
        'client_id': clientId,
        'cree_par': creePar,
        'retour_par': retourPar,
        'date_creation': dateVersDb(dateCreation),
        'date_debut': dateVersDb(dateDebut),
        'date_fin': dateVersDb(dateFin),
        'date_fin_initiale': dateVersDb(dateFinInitiale),
        'tarif_journalier': tarifJournalier,
        'montant_total': montantTotal,
        'montant_modifie': montantModifie ? 1 : 0,
        'montant_modifie_par': montantModifiePar,
        'montant_modifie_le': dateVersDb(montantModifieLe),
        'frais_supplementaires': fraisSupplementaires,
        'etat': etatVersDb(etat),
        'permis_ignore': permisIgnore ? 1 : 0,
        'date_retour_reelle': dateVersDb(dateRetourReelle),
        'km_retour': kmRetour,
        'note_retour': noteRetour,
      };

  factory Deal.fromMap(Map<String, Object?> m) => Deal(
        id: m['id'] as int?,
        vehiculeId: m['vehicule_id'] as int,
        clientId: m['client_id'] as int,
        creePar: m['cree_par'] as int,
        retourPar: m['retour_par'] as int?,
        dateCreation: dateDepuisDb(m['date_creation'])!,
        dateDebut: dateDepuisDb(m['date_debut'])!,
        dateFin: dateDepuisDb(m['date_fin'])!,
        dateFinInitiale: dateDepuisDb(m['date_fin_initiale'])!,
        tarifJournalier: (m['tarif_journalier'] as num).toDouble(),
        montantTotal: (m['montant_total'] as num).toDouble(),
        montantModifie: m['montant_modifie'] == 1,
        montantModifiePar: m['montant_modifie_par'] as int?,
        montantModifieLe: dateDepuisDb(m['montant_modifie_le']),
        fraisSupplementaires:
            (m['frais_supplementaires'] as num).toDouble(),
        etat: etatDepuisDb(m['etat'] as String),
        permisIgnore: m['permis_ignore'] == 1,
        dateRetourReelle: dateDepuisDb(m['date_retour_reelle']),
        kmRetour: m['km_retour'] as int?,
        noteRetour: m['note_retour'] as String?,
      );
}