import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import 'package:flutter_windows_app/screens/home_screen.dart';

void main() async {
  // Initialisation obligatoire pour Flutter desktop
  WidgetsFlutterBinding.ensureInitialized();

  // Attendre que le gestionnaire de fenêtre soit prêt
  await windowManager.ensureInitialized();

  // --- Configuration de la fenêtre Windows ---
  await windowManager.setTitle('TaskWin - Gestionnaire de tâches');
  await windowManager.setMinimumSize(const Size(700, 500));
  await windowManager.setSize(const Size(900, 700));
  await windowManager.center();

  runApp(const TaskWinApp());
}

/// Widget racine de l'application
class TaskWinApp extends StatelessWidget {
  const TaskWinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskWin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0078D7),
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
        ),
        cardTheme: CardTheme(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFF0078D7),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
