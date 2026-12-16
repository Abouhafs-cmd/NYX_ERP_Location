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

class PermissionRefuseeException implements Exception {
  final String message;
  PermissionRefuseeException(
      [this.message = 'Vous n\'avez pas la permission d\'effectuer cette action.']);
  @override
  String toString() => message;
}