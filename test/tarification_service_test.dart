import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/services/tarification_service.dart';

void main() {
  final t = TarificationService();
  final debut = DateTime(2026, 12, 20, 10);

  test('24 h exactement = 1 jour', () {
    expect(t.joursFacturables(debut, DateTime(2026, 12, 21, 10)), 1);
  });

  test('25 h = 2 jours', () {
    expect(t.joursFacturables(debut, DateTime(2026, 12, 21, 11)), 2);
  });

  test('30 minutes = 1 jour (minimum)', () {
    expect(t.joursFacturables(debut, DateTime(2026, 12, 20, 10, 30)), 1);
  });

  test('3 jours pile = 3 jours', () {
    expect(t.joursFacturables(debut, DateTime(2026, 12, 23, 10)), 3);
  });

  test('montant = tarif × jours', () {
    expect(t.calculerMontant(300, debut, DateTime(2026, 12, 21, 11)), 600);
  });
}