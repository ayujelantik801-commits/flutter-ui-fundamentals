// Nama: I Gusti Ayu Putu Jelantik | NIM: 2415051053
import 'package:flutter/material.dart';
import 'app_keys.dart';
import 'screens/explorer_shell.dart';
import 'screens/login_page.dart';
import 'services/auth_service.dart';

class CourseExplorerApp extends StatelessWidget {
  const CourseExplorerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Course Explorer',
      // Dipakai NotificationService untuk menampilkan SnackBar (foreground)
      scaffoldMessengerKey: messengerKey,
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple, useMaterial3: true),
      // Check Session: ada session -> Home, tidak ada -> Login
      home: AuthService.instance.isLoggedIn
          ? const ExplorerShell()
          : const LoginPage(),
    );
  }
}