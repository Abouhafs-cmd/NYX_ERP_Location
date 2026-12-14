import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/models/deal.dart';
import 'package:nyx_erp_location/models/enums.dart';

void main() {
  test('Deal : aller-retour toMap / fromMap', () {
    final d = Deal(
      id: 1, vehiculeId: 2, clientId: 3, creePar: 1,
      dateCreation: DateTime(2026, 12, 14, 10),
      dateDebut: DateTime(2026, 12, 20, 10),
      dateFin: DateTime(2026, 12, 22, 10),
      dateFinInitiale: DateTime(2026, 12, 22, 10),
      tarifJournalier: 300, montantTotal: 600,
      etat: EtatDeal.reservee,
    );
    final d2 = Deal.fromMap(d.toMap());
    expect(d2.etat, EtatDeal.reservee);
    expect(d2.dateFin, DateTime(2026, 12, 22, 10));
    expect(d2.montantTotal, 600);
    expect(d2.montantModifie, false);
  });
}