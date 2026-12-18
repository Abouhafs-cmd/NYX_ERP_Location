import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/models/deal.dart';
import 'package:nyx_erp_location/models/enums.dart';
import 'package:nyx_erp_location/services/deal_service.dart';

void main() {
  final service = DealService();

  DateTime d(int jour, [int heure = 10]) => DateTime(2026, 12, jour, heure);

  // Deal du 20 au 22 décembre, 600 de montant
  Deal deal(EtatDeal etat, {DateTime? retour, double frais = 0}) => Deal(
        vehiculeId: 1, clientId: 1, creePar: 1,
        dateCreation: d(1), dateDebut: d(20), dateFin: d(22),
        dateFinInitiale: d(22), tarifJournalier: 300, montantTotal: 600,
        fraisSupplementaires: frais, etat: etat, dateRetourReelle: retour,
      );

  test('réservation en retard : début dépassé', () {
    final r = deal(EtatDeal.reservee);
    expect(service.reservationEnRetard(r, maintenant: d(21)), true);
    expect(service.reservationEnRetard(r, maintenant: d(19)), false);
  });

  test('réservation en retard : seulement pour une réservation', () {
    final l = deal(EtatDeal.enCours);
    expect(service.reservationEnRetard(l, maintenant: d(21)), false);
  });

  test('location en retard : fin dépassée', () {
    final l = deal(EtatDeal.enCours);
    expect(service.locationEnRetard(l, maintenant: d(23)), true);
    expect(service.locationEnRetard(l, maintenant: d(21)), false);
  });

  test('location en retard : seulement pour une location', () {
    final r = deal(EtatDeal.reservee);
    expect(service.locationEnRetard(r, maintenant: d(23)), false);
  });

  test('durée du retard : location en cours jusqu\'à maintenant', () {
    final l = deal(EtatDeal.enCours);
    expect(service.dureeRetard(l, maintenant: d(23)), const Duration(days: 1));
    expect(service.dureeRetard(l, maintenant: d(21)), Duration.zero);
  });

  test('durée du retard : Deal terminé jusqu\'au retour réel', () {
    final tard = deal(EtatDeal.terminee, retour: d(22, 16));
    final aLHeure = deal(EtatDeal.terminee, retour: d(22, 9));
    expect(service.dureeRetard(tard), const Duration(hours: 6));
    expect(service.dureeRetard(aLHeure), Duration.zero);
  });

  test('durée du retard : zéro pour une réservation', () {
    expect(service.dureeRetard(deal(EtatDeal.reservee), maintenant: d(30)),
        Duration.zero);
  });

  test('solde : montant + frais - paiements', () {
    final avecFrais = deal(EtatDeal.enCours, frais: 50);
    expect(service.calculerSolde(avecFrais, 200), 450);
    expect(service.calculerSolde(avecFrais, 650), 0);
    expect(service.calculerSolde(deal(EtatDeal.enCours), 0), 600);
  });
}