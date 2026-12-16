class TarificationService {
  /// Nombre de jours facturés : tout jour commencé est dû, minimum 1 (RG-14).
  int joursFacturables(DateTime debut, DateTime fin) {
    final minutes = fin.difference(debut).inMinutes;
    final jours = (minutes + 1439) ~/ 1440; // arrondi au jour supérieur
    return jours < 1 ? 1 : jours;
  }

  /// Montant = tarif journalier × jours facturés.
  double calculerMontant(double tarifJour, DateTime debut, DateTime fin) =>
      tarifJour * joursFacturables(debut, fin);
}