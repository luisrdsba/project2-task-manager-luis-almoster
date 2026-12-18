import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/settings_provider.dart';
import 'providers/task_provider.dart';
import 'screens/home_screen.dart';

/// Ponto de entrada da app.
Future<void> main() async {
  // Necessário antes de usar plugins (como o Firebase) antes do runApp.
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Liga a app ao projeto Firebase, com as opções do firebase_options.dart
    // (igual ao Lab 5).
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Se o Firebase não estiver configurado, mostramos um ecrã de erro
    // em vez de a app fechar sem explicação.
    debugPrint('Erro ao iniciar o Firebase: $e');
    runApp(FirebaseErrorApp(error: e.toString()));
    return;
  }

  runApp(
    // MultiProvider disponibiliza os providers a TODOS os ecrãs da app.
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ],
      child: const TaskManagerApp(),
    ),
  );
}

/// Widget raiz: define o tema (cores, tipografia) e o ecrã inicial.
class TaskManagerApp extends StatelessWidget {
  const TaskManagerApp({super.key});

  // Cor base do tema: o Material 3 gera a paleta toda a partir dela.
  static const Color _seedColor = Colors.indigo;

  ThemeData _buildTheme(Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: brightness,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      cardTheme: const CardThemeData(
        margin: EdgeInsets.symmetric(vertical: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Consumer (Lab 3): sempre que o SettingsProvider muda (ex.: tema escuro),
    // só o que está dentro do builder é redesenhado.
    return Consumer<SettingsProvider>(
      builder: (context, settings, child) => MaterialApp(
        title: 'Gestor de Tarefas',
        debugShowCheckedModeBanner: false,
        theme: _buildTheme(Brightness.light),
        darkTheme: _buildTheme(Brightness.dark),
        themeMode: settings.themeMode,
        // Português de Portugal (calendário e textos do sistema em PT).
        locale: const Locale('pt', 'PT'),
        supportedLocales: const [Locale('pt', 'PT')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        // Ecrã principal: tabs em baixo + menu lateral (Drawer).
        home: const HomeScreen(),
      ),
    );
  }
}

/// Ecrã mostrado apenas se o Firebase falhar ao iniciar.
class FirebaseErrorApp extends StatelessWidget {
  final String error;

  const FirebaseErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Não foi possível ligar ao Firebase.',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Confirma que os ficheiros lib/firebase_options.dart e '
                  'android/app/google-services.json existem.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(error, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
