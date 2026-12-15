// Nama: I Gusti Ayu Putu Jelantik | NIM: 2415051053
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/course_provider.dart';
import '../services/auth_service.dart';
import '../student_info.dart';
import '../tahap_13.dart' show FeedbackForm; // reusable widget #3
import 'login_page.dart';

// ---------------------------------------------------------------
// PROFILE: identitas + email akun + tombol Logout + form feedback
// TAHAP 7: Consumer pada satu bagian kecil (jumlah favorit)
// WORKSHEET 9 (Praktik 2): menampilkan email user & tombol Logout
// ---------------------------------------------------------------
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await AuthService.instance.logout(); // Session Removed
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 40,
                  child: Icon(Icons.person, size: 40),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  studentName,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              const Center(child: Text(studentId)),
              const SizedBox(height: 4),
              // Email akun yang sedang login (dari session Supabase)
              Center(child: Text('Login sebagai: ${user?.email ?? '-'}')),
              const SizedBox(height: 4),
              // Hanya baris ini yang dibangun ulang saat favorites berubah
              Consumer<CourseProvider>(
                builder: (context, provider, _) {
                  debugPrint('REBUILD: Profile favorite count (Consumer)');
                  return Center(
                    child: Text('Course favorit: ${provider.favorites.length}'),
                  );
                },
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Logout'),
              ),
              const Divider(height: 32),
              const Text(
                'Kirim Feedback',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const FeedbackForm(),
            ],
          ),
        ),
      ),
    );
  }
}