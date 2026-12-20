import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app_keys.dart';
import '../firebase_options.dart';

// ---------------------------------------------------------------
// PRAKTIK 10 - Handler untuk kondisi BACKGROUND dan TERMINATED.
// Wajib fungsi TOP-LEVEL (di luar class) dan diberi @pragma.
// Didaftarkan di main.dart: FirebaseMessaging.onBackgroundMessage(...)
// ---------------------------------------------------------------
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint('[BACKGROUND] ${message.notification?.title}');
  debugPrint('[BACKGROUND] ${message.notification?.body}');
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  bool _listening = false;

  /// FCM hanya dikonfigurasi untuk Android/iOS. Di Windows/Web semua
  /// method di bawah tidak melakukan apa-apa agar app tetap aman.
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  // Getter (bukan field) supaya FirebaseMessaging.instance tidak
  // diakses di platform yang tidak didukung.
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  // -------------------------------------------------------------
  // PRAKTIK 8 - Notification permission
  // Status: authorized | provisional | denied | notDetermined
  // -------------------------------------------------------------
  Future<AuthorizationStatus> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('Notification permission: ${settings.authorizationStatus.name}');
    return settings.authorizationStatus;
  }

  // -------------------------------------------------------------
  // PRAKTIK 9 - FCM token
  // JANGAN menulis token di source code dan JANGAN commit token.
  // -------------------------------------------------------------
  Future<String?> getToken() async {
    final token = await _messaging.getToken();
    debugPrint('FCM Token: $token');
    return token;
  }

  /// Token dapat berubah, sehingga perubahan perlu didengarkan.
  void listenTokenRefresh(void Function(String token) onRefresh) {
    _messaging.onTokenRefresh.listen((newToken) {
      debugPrint('FCM Token diperbarui');
      onRefresh(newToken);
    });
  }

  /// OPSIONAL - simpan token ke tabel device_tokens (lihat
  /// supabase/supabase_device_tokens.sql). Bila tabel belum dibuat,
  /// error ditangkap dan app tetap berjalan.
  Future<void> saveTokenToSupabase(String token) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    try {
      await Supabase.instance.client.from('device_tokens').upsert({
        'token': token,
        'user_id': user.id,
        'platform': defaultTargetPlatform.name,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Token tidak disimpan ke Supabase (opsional): $e');
    }
  }

  void _showSnack(String text) {
    messengerKey.currentState?.showSnackBar(SnackBar(content: Text(text)));
  }

  // -------------------------------------------------------------
  // PRAKTIK 10 - Inisialisasi: permission, token, dan listener
  // Dipanggil dari ExplorerShell setelah user login.
  // -------------------------------------------------------------
  Future<void> init() async {
    if (!isSupported) return;

    try {
      // 1) Permission (Android 13+ menampilkan dialog sistem)
      final status = await requestPermission();
      _showSnack('Status izin notifikasi: ${status.name}');

      // 2) Token (tampil di debug console)
      final token = await getToken();
      if (token != null) await saveTokenToSupabase(token); // opsional

      // 3) Listener hanya dipasang sekali
      if (_listening) return;
      _listening = true;

      listenTokenRefresh(saveTokenToSupabase); // opsional

      // iOS: tampilkan banner saat aplikasi di foreground
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // FOREGROUND: aplikasi sedang terbuka
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('[FOREGROUND] Notification received');
        debugPrint('title: ${message.notification?.title}');
        debugPrint('body : ${message.notification?.body}');
        debugPrint('data : ${message.data}');

        // Android tidak menampilkan notifikasi sistem saat foreground,
        // jadi tampilkan sendiri di dalam aplikasi.
        final title = message.notification?.title ?? 'Notifikasi';
        final body = message.notification?.body ?? '';
        _showSnack('$title\n$body');
      });

      // BACKGROUND -> user mengetuk notifikasi, app dibuka
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('[OPENED] ${message.notification?.title}');
      });

      // TERMINATED -> app dibuka dari notifikasi
      final initial = await _messaging.getInitialMessage();
      if (initial != null) {
        debugPrint('[TERMINATED -> OPENED] ${initial.notification?.title}');
      }
    } catch (e, st) {
      debugPrint('NotificationService.init gagal: $e');
      debugPrint('$st');
    }
  }
}