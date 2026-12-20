import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'config/supabase_config.dart';
import 'firebase_options.dart';
import 'providers/course_provider.dart';
import 'providers/profile_provider.dart';
import 'repositories/course_repository.dart';
// ignore: unused_import
import 'services/course_api_service.dart'; // tetap ada untuk berpindah ke REST
import 'services/course_data_source.dart';
import 'services/course_supabase_service.dart';
import 'services/notification_service.dart';

const String studentName = 'I Gusti Ayu Putu Jelantik';
const String studentId = '2415051053';

// Dipakai hanya jika berpindah ke REST (json-server).
const String apiBaseUrl = 'http://localhost:3000';

/// Firebase Messaging hanya dikonfigurasi untuk Android (dan iOS).
/// Di Windows/Web, inisialisasi dilewati agar app tetap bisa dijalankan.
bool get _firebaseSupported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // WORKSHEET 9 (Praktik 7): inisialisasi Firebase
  if (_firebaseSupported) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // WORKSHEET 9 (Praktik 10): handler untuk Background & Terminated
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  // Data source aktif: Supabase.
  // Untuk REST: CourseApiService(apiBaseUrl)
  final CourseDataSource dataSource = CourseSupabaseService();
  final repository = CourseRepository(dataSource);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => CourseProvider(repository)..loadCourses(),
        ),
        // WORKSHEET 9: profile + role user yang sedang login
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
      ],
      child: const CourseExplorerApp(),
    ),
  );
}