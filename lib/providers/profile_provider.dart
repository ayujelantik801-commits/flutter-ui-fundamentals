import 'package:flutter/foundation.dart';
import '../services/profile_service.dart';

/// Menyimpan profile + role user yang sedang login agar bisa dibaca
/// oleh semua layar (shared state), tanpa fetch berulang-ulang.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider([ProfileService? service])
      : _service = service ?? ProfileService();

  final ProfileService _service;

  UserProfile? _profile;
  bool _isLoading = false;
  Object? _error;

  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  Object? get error => _error;

  /// Default 'seeker' = hak akses paling kecil, selama profile belum dimuat.
  String get role => _profile?.role ?? 'seeker';

  bool get isOwner => role == 'owner';
  bool get isAdmin => role == 'admin';

  /// Boleh menambah / mengubah / menghapus course (di tampilan).
  bool get canManageCourses => isOwner || isAdmin;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _profile = await _service.getMyProfile();
    } catch (e) {
      _error = e;
      _profile = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Dipanggil saat logout supaya role user lama tidak terbawa.
  void clear() {
    _profile = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}