import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';
import 'bulk_register_students_screen.dart';
import 'register_student_screen.dart';

/// Admin urus akaun pelajar di sini: lihat senarai, tetapkan semula kata
/// laluan, padam akaun, atau daftar akaun pelajar baharu. Pendaftaran akaun
/// HANYA boleh dilakukan oleh admin melalui skrin ini - pelajar tidak boleh
/// mendaftar sendiri.
class ManageStudentsScreen extends StatefulWidget {
  const ManageStudentsScreen({super.key});

  @override
  State<ManageStudentsScreen> createState() => _ManageStudentsScreenState();
}

class _ManageStudentsScreenState extends State<ManageStudentsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthService>().loadStudents();
    });
  }

  Future<void> _confirmDelete(AppUser student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Padam Akaun Pelajar'),
        content:
            Text('Adakah anda pasti mahu memadam akaun "${student.fullName}"? '
                'Tindakan ini tidak boleh dibatalkan.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal')),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Padam'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final ok = await context.read<AuthService>().deleteStudent(student.id);
      if (mounted && !ok) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                context.read<AuthService>().errorMessage ?? 'Gagal memadam.')));
      }
    }
  }

  Future<void> _resetPassword(AppUser student) async {
    final ctrl = TextEditingController();
    final newPassword = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Tetapkan Semula Kata Laluan\n${student.fullName}'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Kata Laluan Baharu'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Batal')),
          ElevatedButton(
              onPressed: () => Navigator.of(context).pop(ctrl.text.trim()),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (newPassword != null && newPassword.isNotEmpty && mounted) {
      final ok = await context
          .read<AuthService>()
          .resetStudentPassword(student.id, newPassword);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(ok
                ? 'Kata laluan berjaya ditetapkan semula.'
                : 'Gagal menetapkan semula kata laluan.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final students = auth.students;

    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${students.length} akaun pelajar',
                  style: TextStyle(color: Colors.grey.shade600)),
              Wrap(
                spacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final navigator = Navigator.of(context);
                      final messenger = ScaffoldMessenger.of(context);
                      final count = await navigator.push<int>(
                        MaterialPageRoute(
                          builder: (_) => const BulkRegisterStudentsScreen(),
                        ),
                      );
                      if (mounted && count != null) {
                        messenger.showSnackBar(SnackBar(
                          content:
                              Text('$count akaun pelajar berjaya didaftarkan.'),
                        ));
                      }
                    },
                    icon: const Icon(Icons.group_add_outlined),
                    label: const Text('Daftar Ramai-ramai / CSV'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const RegisterStudentScreen()),
                      );
                    },
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('Daftar Seorang'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: students.isEmpty
                ? const Center(child: Text('Belum ada akaun pelajar.'))
                : ListView.separated(
                    itemCount: students.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final s = students[index];
                      return AppCard(
                        child: Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: Color(0x1A0F7A5F),
                              child:
                                  Icon(Icons.person, color: AppColors.primary),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(s.fullName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  Text(
                                      'Nama pengguna: ${s.username}'
                                      '${s.className != null ? ' · ${s.className}' : ''}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.lock_reset_outlined),
                              tooltip: 'Tetapkan Semula Kata Laluan',
                              onPressed: () => _resetPassword(s),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.redAccent),
                              tooltip: 'Padam Akaun',
                              onPressed: () => _confirmDelete(s),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
