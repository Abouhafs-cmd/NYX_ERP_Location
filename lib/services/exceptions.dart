class ChevauchementException implements Exception {
  final String message;
  ChevauchementException(
      [this.message = 'Ce véhicule est déjà pris sur cette période.']);
  @override
  String toString() => message;
}

class TransitionInterditeException implements Exception {
  final String message;
  TransitionInterditeException(
      [this.message = 'Ce changement d\'état n\'est pas autorisé.']);
  @override
  String toString() => message;
}

class CinExistantException implements Exception {
  final String message;
  CinExistantException(
      [this.message = 'Un client avec ce CIN existe déjà.']);
  @override
  String toString() => message;
}