// Nama: I Gusti Ayu Putu Jelantik | NIM: 2415051053
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/course.dart';
import '../providers/course_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/error_view.dart';
import '../widgets/explorer_widgets.dart';
import '../widgets/role_guard.dart';
import 'course_actions.dart';
import 'course_form_page.dart';

// ---------------------------------------------------------------
// COURSES: 1 kolom (compact), 2 kolom (medium), 3 kolom (expanded)
// TAHAP 5 (P7): state loading, error (ErrorView + Retry), empty, success
// TAHAP 6 (P7): tombol + untuk membuka form Create Course (POST)
// TAHAP 7 (P7): tombol Edit pada kartu (PUT)
// TAHAP 8 (P7): tombol Hapus + dialog konfirmasi (DELETE)
// TAHAP 7:  Consumer membungkus tiap card agar hanya card yang rebuild
// TAHAP 11: UI hanya membaca state async dari provider
// TAHAP 13: aksi toggle dan buka detail memakai course_actions.dart
//
// WORKSHEET 9 (Praktik 4) - AUTHORIZATION PADA UI:
//   Seeker : hanya melihat daftar & detail (tanpa tombol + / Edit / Hapus)
//   Owner  : melihat + tambah, ubah, hapus
//   Admin  : sama seperti owner (+ fitur administratif)
// Ingat: ini hanya mengamankan tampilan. Database diamankan dengan RLS.
// ---------------------------------------------------------------
class CoursesScreen extends StatelessWidget {
  const CoursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.watch<ProfileProvider>().role;

    return Scaffold(
      body: _buildBody(context),
      // Tombol tambah hanya untuk owner / admin
      floatingActionButton: RoleGuard(
        role: role,
        allowed: const ['owner', 'admin'],
        child: FloatingActionButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CourseFormPage()),
          ),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  // Dialog konfirmasi -> DELETE -> SnackBar.
  // screenContext milik CoursesScreen (tetap ada saat list di-refresh),
  // bukan milik kartu yang ikut hilang saat loadCourses().
  Future<void> _confirmAndDelete(
    BuildContext screenContext,
    Course course,
  ) async {
    final provider = screenContext.read<CourseProvider>();

    final confirmed = await showDialog<bool>(
      context: screenContext,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus course?'),
        content: Text('${course.code} - ${course.title} akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    String message;
    try {
      await provider.deleteCourse(course);
      message = 'Course ${course.code} berhasil dihapus';
    } catch (e) {
      message = 'Gagal menghapus: $e';
    }

    if (!screenContext.mounted) return;
    ScaffoldMessenger.of(screenContext).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildBody(BuildContext screenContext) {
    final provider = screenContext.watch<CourseProvider>();
    // Hanya owner/admin yang boleh melihat tombol Edit & Hapus
    final canManage = screenContext.watch<ProfileProvider>().canManageCourses;

    // 1) LOADING
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // 2) ERROR (pesan + tombol Retry)
    if (provider.error != null) {
      return ErrorView(
        message: 'Gagal memuat: ${provider.error}',
        onRetry: provider.loadCourses,
      );
    }

    // 3) EMPTY
    final courses = provider.courses;
    if (courses.isEmpty) {
      return const Center(child: Text('Data course belum tersedia'));
    }

    // 4) SUCCESS
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        Widget cardFor(Course course) {
          return Consumer<CourseProvider>(
            builder: (context, p, _) {
              debugPrint('REBUILD: CourseCard ${course.code} (Consumer)');
              return CourseCard(
                course: course.toJson(),
                isFavorite: p.isFavorite(course.code),
                onTap: () => openCourseDetail(context, course),
                onToggleFavorite: () =>
                    toggleFavoriteWithFeedback(context, course),
                // null untuk seeker -> tombol Edit/Hapus tidak aktif/tampil
                onEdit: canManage
                    ? () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CourseFormPage(course: course),
                          ),
                        )
                    : null,
                onDelete: canManage
                    ? () => _confirmAndDelete(screenContext, course)
                    : null,
              );
            },
          );
        }

        // Compact: 1 kolom (list)
        if (width < 600) {
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            itemCount: courses.length,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: cardFor(courses[index]),
            ),
          );
        }

        // Medium: 2 kolom, Expanded: 3 kolom
        final columns = width < 840 ? 2 : 3;
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 160,
          ),
          itemCount: courses.length,
          itemBuilder: (context, index) => cardFor(courses[index]),
        );
      },
    );
  }
}