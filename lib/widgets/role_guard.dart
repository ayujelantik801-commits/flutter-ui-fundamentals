import 'package:flutter/material.dart';

/// Hanya menampilkan [child] jika [role] termasuk dalam daftar [allowed].
/// Catatan: ini hanya mengamankan TAMPILAN. Keamanan data tetap
/// ditegakkan di database lewat Row Level Security (Praktik 5).
class RoleGuard extends StatelessWidget {
  const RoleGuard({
    super.key,
    required this.role,
    required this.allowed,
    required this.child,
  });

  final String role;
  final List<String> allowed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return allowed.contains(role) ? child : const SizedBox.shrink();
  }
}