import 'dart:convert';

import 'package:dbcrypt/dbcrypt.dart';

import '../database/utilisateur_repository.dart';
import '../models/enums.dart';
import '../models/utilisateur.dart';

class AuthService {
  AuthService({UtilisateurRepository? repository})
      : _repository = repository ?? UtilisateurRepository();

  final UtilisateurRepository _repository;
  final DBCrypt _bcrypt = DBCrypt();

  Utilisateur? _currentUser;

  Utilisateur? get currentUser => _currentUser;

  /// Vérifie si le premier administrateur doit encore être créé.
  Future<bool> needsInitialAdmin() {
    return _repository.estVide();
  }

  /// Connexion d'un administrateur ou d'un employé.
  Future<Utilisateur?> login({
    required String username,
    required String password,
  }) async {
    if (username.trim().isEmpty || password.isEmpty) {
      return null;
    }

    final utilisateur = await _repository.lireParNom(username.trim());

    if (utilisateur == null || !utilisateur.actif) {
      return null;
    }

    bool motDePasseValide;

    try {
      motDePasseValide = _bcrypt.checkpw(
        password,
        utilisateur.motDePasseHash,
      );
    } catch (_) {
      // Hash invalide ou format non reconnu.
      return null;
    }

    if (!motDePasseValide) {
      return null;
    }

    _currentUser = utilisateur;
    return utilisateur;
  }

  /// Crée le premier administrateur avec un mot de passe BCrypt.
  Future<int> createInitialAdmin({
    required String username,
    required String fullName,
    required String password,
  }) async {
    final nomUtilisateur = username.trim();
    final nomComplet = fullName.trim();

    if (nomUtilisateur.isEmpty || nomComplet.isEmpty) {
      throw ArgumentError('Veuillez remplir tous les champs.');
    }

    if (password.length < 12) {
      throw ArgumentError(
        'Le mot de passe doit contenir au moins 12 caractères.',
      );
    }

    if (utf8.encode(password).length > 72) {
      throw ArgumentError(
        'Le mot de passe dépasse la limite de 72 octets de BCrypt.',
      );
    }

    final hash = _bcrypt.hashpw(
      password,
      _bcrypt.gensalt(),
    );

    final admin = Utilisateur(
      nomUtilisateur: nomUtilisateur,
      motDePasseHash: hash,
      nomComplet: nomComplet,
      role: Role.admin,
    );

    return _repository.insererPremierAdmin(admin);
  }

  Future<void> logout() async {
    _currentUser = null;
  }
}