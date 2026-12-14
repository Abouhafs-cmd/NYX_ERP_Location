// ---------- Role (table utilisateur, colonne role) ----------
enum Role { admin, employe }

String roleVersDb(Role r) {
  switch (r) {
    case Role.admin:
      return 'ADMIN';
    case Role.employe:
      return 'EMPLOYE';
  }
}

Role roleDepuisDb(String s) {
  switch (s) {
    case 'ADMIN':
      return Role.admin;
    case 'EMPLOYE':
      return Role.employe;
    default:
      throw ArgumentError('Rôle inconnu : $s');
  }
}

// ---------- EtatDeal (table deal, colonne etat) ----------
enum EtatDeal { reservee, enCours, terminee, annulee }

String etatVersDb(EtatDeal e) {
  switch (e) {
    case EtatDeal.reservee:
      return 'RESERVEE';
    case EtatDeal.enCours:
      return 'EN_COURS';
    case EtatDeal.terminee:
      return 'TERMINEE';
    case EtatDeal.annulee:
      return 'ANNULEE';
  }
}

EtatDeal etatDepuisDb(String s) {
  switch (s) {
    case 'RESERVEE':
      return EtatDeal.reservee;
    case 'EN_COURS':
      return EtatDeal.enCours;
    case 'TERMINEE':
      return EtatDeal.terminee;
    case 'ANNULEE':
      return EtatDeal.annulee;
    default:
      throw ArgumentError('État inconnu : $s');
  }
}

// ---------- ModePaiement (table paiement, colonne mode) ----------
enum ModePaiement { especes, carte }

String modeVersDb(ModePaiement m) {
  switch (m) {
    case ModePaiement.especes:
      return 'ESPECES';
    case ModePaiement.carte:
      return 'CARTE';
  }
}

ModePaiement modeDepuisDb(String s) {
  switch (s) {
    case 'ESPECES':
      return ModePaiement.especes;
    case 'CARTE':
      return ModePaiement.carte;
    default:
      throw ArgumentError('Mode de paiement inconnu : $s');
  }
}

// ---------- StatutVehicule (calculé, jamais stocké) ----------
enum StatutVehicule { disponible, reserve, loue, indisponible }