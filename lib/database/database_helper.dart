import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();

  Database? _db;

  /// Renvoie la base ouverte (l'ouvre à la première demande).
  Future<Database> get database async => _db ??= await _ouvrir();

  /// Sert aux tests : on lui donne une base en mémoire à utiliser.
  void utiliserBase(Database db) => _db = db;

  Future<Database> _ouvrir() async {
    final chemin = join(await getDatabasesPath(), 'nyx_erp_location.db');
    return openDatabase(
      chemin,
      version: 1,
      // Exécuté à CHAQUE ouverture : active le contrôle des clés étrangères.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      // Exécuté une seule fois, à la création du fichier.
      onCreate: (db, version) => creerTables(db),
    );
  }

  /// Crée les 5 tables et les index. Public pour pouvoir l'appeler dans les tests.
  static Future<void> creerTables(Database db) async {
    for (final sql in _scriptCreation) {
      await db.execute(sql);
    }
  }
}

const _scriptCreation = [
  '''
CREATE TABLE utilisateur (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nom_utilisateur TEXT NOT NULL UNIQUE,
  mot_de_passe_hash TEXT NOT NULL,
  nom_complet TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('ADMIN', 'EMPLOYE')),
  actif INTEGER NOT NULL DEFAULT 1 CHECK (actif IN (0, 1)),
  p1_montants INTEGER NOT NULL DEFAULT 0 CHECK (p1_montants IN (0, 1)),
  p2_paiements INTEGER NOT NULL DEFAULT 0 CHECK (p2_paiements IN (0, 1)),
  p3_archiver INTEGER NOT NULL DEFAULT 0 CHECK (p3_archiver IN (0, 1)),
  p4_annuler_deal INTEGER NOT NULL DEFAULT 0 CHECK (p4_annuler_deal IN (0, 1))
)''',
  '''
CREATE TABLE vehicule (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  marque TEXT NOT NULL,
  modele TEXT NOT NULL,
  immatriculation TEXT NOT NULL UNIQUE,
  annee INTEGER NOT NULL,
  couleur TEXT,
  tarif_journalier REAL NOT NULL CHECK (tarif_journalier >= 0),
  kilometrage INTEGER NOT NULL DEFAULT 0 CHECK (kilometrage >= 0),
  photo TEXT,
  indisponible INTEGER NOT NULL DEFAULT 0 CHECK (indisponible IN (0, 1)),
  archive INTEGER NOT NULL DEFAULT 0 CHECK (archive IN (0, 1))
)''',
  '''
CREATE TABLE client (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nom TEXT NOT NULL,
  prenom TEXT NOT NULL,
  date_naissance TEXT NOT NULL,
  cin TEXT NOT NULL UNIQUE,
  telephone TEXT NOT NULL,
  adresse TEXT,
  numero_permis TEXT NOT NULL,
  expiration_permis TEXT NOT NULL,
  archive INTEGER NOT NULL DEFAULT 0 CHECK (archive IN (0, 1))
)''',
  '''
CREATE TABLE deal (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  vehicule_id INTEGER NOT NULL REFERENCES vehicule (id),
  client_id INTEGER NOT NULL REFERENCES client (id),
  cree_par INTEGER NOT NULL REFERENCES utilisateur (id),
  retour_par INTEGER REFERENCES utilisateur (id),
  date_creation TEXT NOT NULL,
  date_debut TEXT NOT NULL,
  date_fin TEXT NOT NULL,
  date_fin_initiale TEXT NOT NULL,
  tarif_journalier REAL NOT NULL CHECK (tarif_journalier >= 0),
  montant_total REAL NOT NULL CHECK (montant_total >= 0),
  montant_modifie INTEGER NOT NULL DEFAULT 0 CHECK (montant_modifie IN (0, 1)),
  montant_modifie_par INTEGER REFERENCES utilisateur (id),
  montant_modifie_le TEXT,
  frais_supplementaires REAL NOT NULL DEFAULT 0 CHECK (frais_supplementaires >= 0),
  etat TEXT NOT NULL CHECK (etat IN ('RESERVEE', 'EN_COURS', 'TERMINEE', 'ANNULEE')),
  permis_ignore INTEGER NOT NULL DEFAULT 0 CHECK (permis_ignore IN (0, 1)),
  date_retour_reelle TEXT,
  km_retour INTEGER,
  note_retour TEXT,
  CHECK (date_fin > date_debut),
  CHECK (etat <> 'TERMINEE' OR (date_retour_reelle IS NOT NULL AND km_retour IS NOT NULL))
)''',
  '''
CREATE TABLE paiement (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  deal_id INTEGER NOT NULL REFERENCES deal (id),
  enregistre_par INTEGER NOT NULL REFERENCES utilisateur (id),
  montant REAL NOT NULL CHECK (montant > 0),
  date TEXT NOT NULL,
  mode TEXT NOT NULL CHECK (mode IN ('ESPECES', 'CARTE')),
  annule INTEGER NOT NULL DEFAULT 0 CHECK (annule IN (0, 1)),
  annule_par INTEGER REFERENCES utilisateur (id),
  annule_le TEXT
)''',
  'CREATE INDEX idx_deal_vehicule_dates ON deal (vehicule_id, date_debut, date_fin)',
  'CREATE INDEX idx_deal_client ON deal (client_id)',
  'CREATE INDEX idx_paiement_deal ON paiement (deal_id)',
];