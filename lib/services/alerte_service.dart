class AlerteService {
  bool permisExpire(DateTime expiration, DateTime finPrevue) {
    final jourExpiration = DateTime(
      expiration.year,
      expiration.month,
      expiration.day,
    );

    final jourFin = DateTime(finPrevue.year, finPrevue.month, finPrevue.day);

    return jourExpiration.isBefore(jourFin);
  }

  bool paiementIncomplet(bool estLocation, double solde) {
    return estLocation && solde > 0;
  }

  Duration dureeRetard(DateTime finPrevue, DateTime retour) {
    if (retour.isAfter(finPrevue)) {
      return retour.difference(finPrevue);
    }

    return Duration.zero;
  }

  List<String> alertesDeal({
    required DateTime expirationPermis,
    required DateTime finPrevue,
    required bool estLocation,
    required double solde,
  }) {
    List<String> alertes = [];

    if (permisExpire(expirationPermis, finPrevue)) {
      alertes.add('Le permis expire avant la fin du Deal.');
    }

    if (paiementIncomplet(estLocation, solde)) {
      alertes.add('Le paiement est incomplet.');
    }

    return alertes;
  }
}
