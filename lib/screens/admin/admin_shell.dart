import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../theme.dart';
import 'admin_dashboard_screen.dart';
import 'manage_topics_screen.dart';
import 'manage_quiz_screen.dart';
import 'manage_multimedia_screen.dart';
import 'manage_audio_screen.dart';
import 'manage_announcements_screen.dart';
import 'manage_students_screen.dart';
import 'student_progress_screen.dart';
import 'admin_login_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _NavItem {
  final IconData icon;
  final String label;
  final Widget screen;
  const _NavItem(this.icon, this.label, this.screen);
}

class _AdminShellState extends State<AdminShell> {
  int _selected = 0;

  final List<_NavItem> _items = const [
    _NavItem(Icons.dashboard_outlined, 'Papan Pemuka', AdminDashboardScreen()),
    _NavItem(Icons.menu_book_outlined, 'Urus Topik', ManageTopicsScreen()),
    _NavItem(Icons.quiz_outlined, 'Urus Kuiz', ManageQuizScreen()),
    _NavItem(Icons.movie_outlined, 'Multimedia', ManageMultimediaScreen()),
    _NavItem(Icons.audiotrack_outlined, 'Audio (Doa)', ManageAudioScreen()),
    _NavItem(Icons.people_outline, 'Akaun Pelajar', ManageStudentsScreen()),
    _NavItem(
        Icons.insights_outlined, 'Kemajuan Pelajar', StudentProgressScreen()),
    _NavItem(
        Icons.campaign_outlined, 'Pengumuman', ManageAnnouncementsScreen()),
  ];

  void _logout() {
    context.read<AuthService>().logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;

    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 240,
            color: AppColors.primaryDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 28),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Icon(Icons.mosque_rounded, color: Colors.white, size: 28),
                      SizedBox(width: 10),
                      Text(
                        'E-Ibadah',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Portal Admin',
                    style:
                        TextStyle(color: Colors.white.withValues(alpha: 0.6)),
                  ),
                ),
                const SizedBox(height: 30),
                Expanded(
                  child: ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      final isSelected = index == _selected;
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 3),
                        child: Material(
                          color: isSelected
                              ? Colors.white.withOpacity(0.15)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          child: ListTile(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                            leading: Icon(item.icon, color: Colors.white),
                            title: Text(item.label,
                                style: const TextStyle(color: Colors.white)),
                            onTap: () => setState(() => _selected = index),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Divider(color: Colors.white24, height: 1),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: Colors.white24,
                      child: Icon(Icons.person, color: Colors.white),
                    ),
                    title: Text(
                      user?.fullName ?? 'Admin',
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.logout, color: Colors.white70),
                      onPressed: _logout,
                      tooltip: 'Log keluar',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border:
                        Border(bottom: BorderSide(color: Colors.grey.shade200)),
                  ),
                  child: Row(
                    children: [
                      Text(
                        _items[_selected].label,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _items[_selected].screen),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
