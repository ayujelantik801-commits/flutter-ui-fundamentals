import 'package:flutter/material.dart';

/// Kunci global agar SnackBar bisa ditampilkan dari luar widget
/// (misalnya dari NotificationService saat notifikasi diterima di foreground).
final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();