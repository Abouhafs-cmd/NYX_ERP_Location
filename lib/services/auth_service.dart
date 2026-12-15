class AuthService {
  // Connexion temporaire : en attente de la base de données.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      return false;
    }

    // TODO: Connecter avec la base de données.
    return false;
  }

  // Inscription temporaire : en attente de la base de données.
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    required String cin,
  }) async {
    if (fullName.trim().isEmpty ||
        email.trim().isEmpty ||
        password.isEmpty ||
        cin.trim().isEmpty) {
      return false;
    }

    // TODO: Connecter avec la base de données.
    return false;
  }

  Future<void> logout() async {
    // TODO: Supprimer la session utilisateur.
  }
}