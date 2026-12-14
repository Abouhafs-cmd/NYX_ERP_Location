import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/services/alerte_service.dart';

void main() {
  final service = AlerteService();

  test('Permis expiré', () {
    expect(
      service.permisExpire(DateTime(2026, 12, 20), DateTime(2026, 12, 25)),
      true,
    );
  });

  test('Permis valide', () {
    expect(
      service.permisExpire(DateTime(2027, 1, 1), DateTime(2026, 12, 25)),
      false,
    );
  });

  test('Paiement incomplet', () {
    expect(service.paiementIncomplet(true, 500), true);
  });

  test('Réservation sans paiement', () {
    expect(service.paiementIncomplet(false, 500), false);
  });

  test('Calcul du retard', () {
    final retard = service.dureeRetard(
      DateTime(2026, 12, 20, 10),
      DateTime(2026, 12, 20, 13),
    );

    expect(retard.inHours, 3);
  });
}
