import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../supabase_config.dart';
import '../utils/student_csv_parser.dart';

class BulkStudentRegistrationResult {
  final int registeredCount;
  final List<String> errors;

  const BulkStudentRegistrationResult({
    required this.registeredCount,
    required this.errors,
  });
}

/// Mengendalikan log masuk untuk kedua-dua portal:
/// - Admin (guru) log masuk di papan pemuka web.
/// - Pelajar log masuk di aplikasi mudah alih menggunakan nama pengguna &
///   kata laluan yang diberikan oleh guru (lihat Skop, seksyen 1.3).
///
/// Akaun pelajar HANYA boleh didaftarkan oleh admin melalui skrin
/// "Daftar Akaun Pelajar" - tiada pendaftaran awam/kendiri.
class AuthService extends ChangeNotifier {
  AppUser? _currentUser;
  String? _errorMessage;
  bool _isLoading = false;

  AppUser? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentUser != null;

  List<AppUser> _students = [];
  List<AppUser> get students => _students;

  String _hash(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  Future<bool> login(
      String username, String password, UserRole expectedRole) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final rows = await supabase
          .from('app_users')
          .select()
          .eq('username', username.trim())
          .eq('role', expectedRole.value)
          .limit(1);

      if (rows.isEmpty) {
        _errorMessage = expectedRole == UserRole.admin
            ? 'Nama pengguna atau kata laluan admin tidak sah.'
            : 'Nama pengguna atau kata laluan pelajar tidak sah.';
        return false;
      }

      final row = rows.first;
      if (row['password_hash'] != _hash(password)) {
        _errorMessage = 'Nama pengguna atau kata laluan tidak sah.';
        return false;
      }

      _currentUser = AppUser.fromMap(row);
      return true;
    } catch (e) {
      _errorMessage = 'Ralat sambungan pangkalan data: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Hanya boleh dipanggil oleh admin yang sudah log masuk. Mencipta akaun
  /// pelajar baharu terus di dalam pangkalan data.
  Future<bool> registerAdmin({
    required String username,
    required String password,
    required String fullName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final existing = await supabase
          .from('app_users')
          .select('id')
          .eq('username', username.trim())
          .limit(1);

      if (existing.isNotEmpty) {
        _errorMessage = 'Nama pengguna ini sudah digunakan.';
        return false;
      }

      await supabase.from('app_users').insert({
        'username': username.trim(),
        'password_hash': _hash(password),
        'full_name': fullName.trim(),
        'role': UserRole.admin.value,
        'class_name': null,
      });

      return true;
    } catch (e) {
      _errorMessage = 'Ralat semasa mendaftar admin: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> registerStudent({
    required String username,
    required String password,
    required String fullName,
    String? className,
  }) async {
    if (_currentUser?.role != UserRole.admin) {
      _errorMessage = 'Hanya admin boleh mendaftarkan akaun pelajar.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final existing = await supabase
          .from('app_users')
          .select('id')
          .eq('username', username.trim())
          .limit(1);

      if (existing.isNotEmpty) {
        _errorMessage = 'Nama pengguna ini sudah digunakan.';
        return false;
      }

      await supabase.from('app_users').insert({
        'username': username.trim(),
        'password_hash': _hash(password),
        'full_name': fullName.trim(),
        'role': UserRole.student.value,
        'class_name': (className == null || className.trim().isEmpty)
            ? null
            : className.trim(),
      });

      await loadStudents();
      return true;
    } catch (e) {
      _errorMessage = 'Ralat semasa mendaftar: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<BulkStudentRegistrationResult> registerStudents(
      List<StudentCsvRecord> registrations) async {
    if (_currentUser?.role != UserRole.admin) {
      _errorMessage = 'Hanya admin boleh mendaftarkan akaun pelajar.';
      notifyListeners();
      return const BulkStudentRegistrationResult(
        registeredCount: 0,
        errors: ['Hanya admin boleh mendaftarkan akaun pelajar.'],
      );
    }
    if (registrations.isEmpty) {
      return const BulkStudentRegistrationResult(
        registeredCount: 0,
        errors: ['Tiada rekod pelajar untuk didaftarkan.'],
      );
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final existingRows = await supabase.from('app_users').select('username');
      final existingUsernames = existingRows
          .map((row) => (row['username'] as String).toLowerCase())
          .toSet();
      final seenUsernames = <String>{};
      final rowsToInsert = <Map<String, dynamic>>[];
      final errors = <String>[];

      for (var index = 0; index < registrations.length; index++) {
        final registration = registrations[index];
        final rowNumber = index + 1;
        final username = registration.username.trim();
        final normalizedUsername = username.toLowerCase();
        final issues = <String>[];
        if (registration.fullName.trim().isEmpty) {
          issues.add('nama penuh wajib diisi');
        }
        if (username.isEmpty) {
          issues.add('nama pengguna wajib diisi');
        } else if (existingUsernames.contains(normalizedUsername)) {
          issues.add('nama pengguna "$username" sudah digunakan');
        } else if (!seenUsernames.add(normalizedUsername)) {
          issues.add('nama pengguna "$username" berulang dalam senarai');
        }
        if (registration.password.length < 4) {
          issues.add('kata laluan mesti sekurang-kurangnya 4 aksara');
        }
        if (issues.isNotEmpty) {
          errors.add('Rekod $rowNumber: ${issues.join('; ')}.');
          continue;
        }

        rowsToInsert.add({
          'username': username,
          'password_hash': _hash(registration.password),
          'full_name': registration.fullName.trim(),
          'role': UserRole.student.value,
          'class_name': registration.className?.trim().isNotEmpty == true
              ? registration.className!.trim()
              : null,
        });
      }

      var registeredCount = 0;
      if (rowsToInsert.isNotEmpty) {
        await supabase.from('app_users').insert(rowsToInsert);
        registeredCount = rowsToInsert.length;
        await loadStudents();
        if (_errorMessage != null) {
          errors.add('Akaun berjaya disimpan tetapi senarai pelajar gagal '
              'dimuat semula: $_errorMessage');
        }
      }
      _errorMessage = errors.isEmpty ? null : errors.join('\n');
      return BulkStudentRegistrationResult(
        registeredCount: registeredCount,
        errors: errors,
      );
    } catch (e) {
      _errorMessage = 'Ralat semasa mendaftar pelajar: $e';
      return BulkStudentRegistrationResult(
        registeredCount: 0,
        errors: [_errorMessage!],
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadStudents() async {
    try {
      final rows = await supabase
          .from('app_users')
          .select()
          .eq('role', UserRole.student.value)
          .order('full_name');
      _students = rows.map((row) => AppUser.fromMap(row)).toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Gagal memuatkan senarai pelajar: $e';
      notifyListeners();
    }
  }

  Future<bool> deleteStudent(String id) async {
    try {
      await supabase.from('app_users').delete().eq('id', id);
      _students.removeWhere((s) => s.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Gagal memadam akaun pelajar: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> resetStudentPassword(String id, String newPassword) async {
    try {
      await supabase
          .from('app_users')
          .update({'password_hash': _hash(newPassword)}).eq('id', id);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menetapkan semula kata laluan: $e';
      notifyListeners();
      return false;
    }
  }

  void logout() {
    _currentUser = null;
    _students = [];
    notifyListeners();
  }
}
