// Nama: I Gusti Ayu Putu Jelantik | NIM: 2415051053
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/course_provider.dart';
import '../providers/profile_provider.dart';
import '../services/auth_service.dart';
import '../student_info.dart';
import '../tahap_13.dart' show FeedbackForm; // reusable widget #3
import 'login_page.dart';

// ---------------------------------------------------------------
// PROFILE: identitas + data akun (Nama, Email, Role) + Logout + feedback
// TAHAP 7: Consumer pada satu bagian kecil (jumlah favorit)
// WORKSHEET 9: data akun dibaca dari ProfileProvider (shared state)
// ---------------------------------------------------------------
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final profileProvider = context.read<ProfileProvider>();
    await AuthService.instance.logout(); // Session Removed
    profileProvider.clear(); // role user lama tidak boleh terbawa
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  Widget _accountInfo(ProfileProvider pp) {
    if (pp.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final p = pp.profile;
    if (pp.error != null || p == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: Text('Gagal memuat profil')),
      );
    }
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Nama'),
            subtitle: Text(p.name.isEmpty ? '-' : p.name),
          ),
          ListTile(
            leading: const Icon(Icons.email),
            title: const Text('Email'),
            subtitle: Text(p.email),
          ),
          ListTile(
            leading: const Icon(Icons.badge),
            title: const Text('Role'),
            subtitle: Text(p.role),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();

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
              // Hanya baris ini yang dibangun ulang saat favorites berubah
              Consumer<CourseProvider>(
                builder: (context, provider, _) {
                  debugPrint('REBUILD: Profile favorite count (Consumer)');
                  return Center(
                    child: Text('Course favorit: ${provider.favorites.length}'),
                  );
                },
              ),
              const SizedBox(height: 12),
              _accountInfo(profileProvider),
              const SizedBox(height: 12),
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