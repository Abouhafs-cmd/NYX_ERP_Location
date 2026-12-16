import 'enums.dart';
import 'vehicule.dart';

class VehiculeStatut {
  final Vehicule vehicule;
  final StatutVehicule statut;

  VehiculeStatut(this.vehicule, this.statut);

  /// Seul un véhicule disponible peut être choisi pour un nouveau Deal.
  bool get estDisponible => statut == StatutVehicule.disponible;
}