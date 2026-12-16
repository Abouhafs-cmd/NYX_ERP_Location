import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:nyx_erp_location/database/database_helper.dart';
import 'package:nyx_erp_location/database/utilisateur_repository.dart';
import 'package:nyx_erp_location/models/enums.dart';
import 'package:nyx_erp_location/models/utilisateur.dart';
import 'package:nyx_erp_location/services/auth_service.dart';

void main() {
  late Database db;
  late AuthService auth;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await openDatabase(inMemoryDatabasePath);

    await DatabaseHelper.creerTables(db);

    DatabaseHelper.instance.utiliserBase(db);

    auth = AuthService();
  });

  tearDown(() async {
    await db.close();
  });

  test('La base est initialement vide', () async {
    expect(await auth.needsInitialAdmin(), isTrue);
  });

  test('Creation du premier administrateur', () async {
    final id = await auth.createInitialAdmin(
      username: 'admin',
      fullName: 'Administrateur',
      password: 'NyxStrongPassword2026!',
    );

    expect(id, greaterThan(0));
    expect(await auth.needsInitialAdmin(), isFalse);

    final admin = await UtilisateurRepository().lireParNom('admin');

    expect(admin, isNotNull);
    expect(admin!.estAdmin, isTrue);
    expect(admin.motDePasseHash, isNot('NyxStrongPassword2026!'));
  });

  test('Connexion avec un mot de passe correct', () async {
    await auth.createInitialAdmin(
      username: 'admin',
      fullName: 'Administrateur',
      password: 'NyxStrongPassword2026!',
    );

    final user = await auth.login(
      username: 'admin',
      password: 'NyxStrongPassword2026!',
    );

    expect(user, isNotNull);
    expect(user!.nomUtilisateur, 'admin');
    expect(auth.currentUser, isNotNull);
  });

  test('Connexion refusee avec un mauvais mot de passe', () async {
    await auth.createInitialAdmin(
      username: 'admin',
      fullName: 'Administrateur',
      password: 'NyxStrongPassword2026!',
    );

    final user = await auth.login(
      username: 'admin',
      password: 'WrongPassword2026!',
    );

    expect(user, isNull);
  });

  test('Impossible de creer deux administrateurs initiaux', () async {
    await auth.createInitialAdmin(
      username: 'admin',
      fullName: 'Administrateur',
      password: 'NyxStrongPassword2026!',
    );

    await expectLater(
      auth.createInitialAdmin(
        username: 'admin2',
        fullName: 'Deuxieme administrateur',
        password: 'AnotherStrongPassword2026!',
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('Refuse la creation avec un mot de passe trop court', () async {
    await expectLater(
      auth.createInitialAdmin(
        username: 'admin',
        fullName: 'Administrateur',
        password: '123456',
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('Connexion refusee pour un utilisateur inactif', () async {
    await UtilisateurRepository().inserer(
      Utilisateur(
        nomUtilisateur: 'employe_test',
        motDePasseHash: 'hash_non_utilise',
        nomComplet: 'Employe Test',
        role: Role.employe,
        actif: false,
      ),
    );

    final user = await auth.login(
      username: 'employe_test',
      password: 'SomePassword2026!',
    );

    expect(user, isNull);
  });
}