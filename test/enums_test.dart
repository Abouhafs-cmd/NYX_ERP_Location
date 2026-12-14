import 'package:flutter_test/flutter_test.dart';
import 'package:nyx_erp_location/models/enums.dart';

void main() {
  test('EtatDeal : aller-retour', () {
    expect(etatVersDb(EtatDeal.enCours), 'EN_COURS');
    expect(etatDepuisDb('TERMINEE'), EtatDeal.terminee);
  });

  test('Role et ModePaiement', () {
    expect(roleVersDb(Role.admin), 'ADMIN');
    expect(modeDepuisDb('CARTE'), ModePaiement.carte);
  });

  test('un texte inconnu lance une erreur', () {
    expect(() => etatDepuisDb('AUTRE'), throwsArgumentError);
  });
}