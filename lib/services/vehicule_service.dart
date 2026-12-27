
import '../database/vehicule_repository.dart';
import '../database/deal_repository.dart';
import '../models/vehicule.dart';
import '../models/enums.dart';
import 'exceptions.dart';

class VehiculeService {
  VehiculeService({
    VehiculeRepository? vehiculeRepository,
    DealRepository? dealRepository,
  })  : _vehicules = vehiculeRepository ?? VehiculeRepository(),
        _deals = dealRepository ?? DealRepository();

  final VehiculeRepository _vehicules;
  final DealRepository _deals;

  Future<List<Vehicule>> lister() => _vehicules.lireTous();

  Future<int> creer(Vehicule v) async {
    if (v.marque.trim().isEmpty ||
        v.modele.trim().isEmpty ||
        v.immatriculation.trim().isEmpty) {
      throw ArgumentError('Veuillez remplir les champs obligatoires.');
    }

    if (v.annee <= 0 ||
        v.kilometrage < 0 ||
        !v.tarifJournalier.isFinite ||
        v.tarifJournalier < 0) {
      throw ArgumentError('Les informations du véhicule sont invalides.');
    }

    final vehicule = Vehicule(
      marque: v.marque.trim(),
      modele: v.modele.trim(),
      immatriculation: v.immatriculation.trim().toUpperCase(),
      annee: v.annee,
      couleur: v.couleur?.trim(),
      tarifJournalier: v.tarifJournalier,
      kilometrage: v.kilometrage,
      photo: v.photo,
      indisponible: v.indisponible,
      archive: v.archive,
    );

    try {
      return await _vehicules.inserer(vehicule);
    } catch (e) {
      if (e.toString().contains(
          'UNIQUE constraint failed: vehicule.immatriculation')) {
        throw ArgumentError('Cette immatriculation existe déjà.');
      }
      rethrow;
    }
  }

  Future<String?> marquerIndisponible(
    int vehiculeId,
    bool indisponible, {
    bool confirmerReservation = false,
  }) async {
    final vehicule = await _vehicules.lireParId(vehiculeId);

    if (vehicule == null || vehicule.archive) {
      throw ArgumentError('Véhicule introuvable.');
    }

    if (indisponible) {
      final deals = await _deals.lireParVehicule(vehiculeId);

      final locationEnCours = deals.any(
        (deal) => deal.etat == EtatDeal.enCours,
      );

      if (locationEnCours) {
        throw TransitionInterditeException(
          'Ce véhicule est actuellement en location.',
        );
      }

      final reservationEnCours = deals.any(
        (deal) => deal.etat == EtatDeal.reservee,
      );

      if (reservationEnCours && !confirmerReservation) {
        return 'Attention : ce véhicule possède une réservation. '
            'Confirmez-vous son indisponibilité ?';
      }
    }

    await _vehicules.modifier(
      Vehicule(
        id: vehicule.id,
        marque: vehicule.marque,
        modele: vehicule.modele,
        immatriculation: vehicule.immatriculation,
        annee: vehicule.annee,
        couleur: vehicule.couleur,
        tarifJournalier: vehicule.tarifJournalier,
        kilometrage: vehicule.kilometrage,
        photo: vehicule.photo,
        indisponible: indisponible,
        archive: vehicule.archive,
      ),
    );

    return null;
  }
}
