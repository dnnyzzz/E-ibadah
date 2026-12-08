import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'theme.dart';
import 'screens/admin/admin_login_screen.dart';
import 'screens/student/student_login_screen.dart';

/// E-Ibadah mempunyai satu kod sumber Flutter dengan dua antara muka:
/// - Dibuka di web -> Portal Admin (guru urus kuiz, multimedia, audio,
///   akaun pelajar dan pengumuman).
/// - Dibuka di Android/iOS -> Portal Pelajar (aplikasi mesra mudah alih).
///
/// Ini menepati skop laporan projek: "The system will be developed as a
/// web or mobile-based application" dengan log masuk yang mudah untuk
/// guru dan pelajar.
class EIbadahApp extends StatelessWidget {
  const EIbadahApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'E-Ibadah',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: kIsWeb ? const AdminLoginScreen() : const StudentLoginScreen(),
    );
  }
}
