import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

import 'presentation/pages/initial_admin_page.dart';
import 'presentation/pages/login_page.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation de SQLite pour Windows et Linux.
  final isDesktop =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux);

  if (isDesktop) {
    sqfliteFfiInit();

    databaseFactory = databaseFactoryFfi;

    // Dossier permanent de stockage de la base de données.
    final appDirectory = await getApplicationSupportDirectory();

    await databaseFactory.setDatabasesPath(
      p.join(appDirectory.path, 'databases'),
    );
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.needsInitialAdminCheck});

  // Permet de tester l'application sans ouvrir une vraie base SQLite.
  final Future<bool> Function()? needsInitialAdminCheck;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NYX ERP Location',

      // Compatibilité avec les widgets Flutter Material.
      builder: (context, child) {
        return MaterialUiCompatibilityBridge(child: child!);
      },

      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),

      home: AppEntryPage(needsInitialAdminCheck: needsInitialAdminCheck),
    );
  }
}

class AppEntryPage extends StatefulWidget {
  const AppEntryPage({super.key, this.needsInitialAdminCheck});

  final Future<bool> Function()? needsInitialAdminCheck;

  @override
  State<AppEntryPage> createState() => _AppEntryPageState();
}

class _AppEntryPageState extends State<AppEntryPage> {
  late Future<bool> _setupFuture;

  @override
  void initState() {
    super.initState();
    _loadSetupStatus();
  }

  // Vérifie si le premier administrateur existe.
  void _loadSetupStatus() {
    _setupFuture =
        widget.needsInitialAdminCheck?.call() ??
        AuthService().needsInitialAdmin();
  }

  // Permet de relancer la vérification en cas d'erreur.
  void _retry() {
    setState(_loadSetupStatus);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _setupFuture,
      builder: (context, snapshot) {
        // Chargement de la base de données.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Erreur lors de l'accès à SQLite.
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Impossible de charger la base de données.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _retry,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // Première utilisation : création du premier administrateur.
        if (snapshot.data == true) {
          return const InitialAdminPage();
        }

        // Un administrateur existe déjà : afficher Login.
        return const LoginPage();
      },
    );
  }
}
