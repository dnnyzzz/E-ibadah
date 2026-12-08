import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';
import 'supabase_config.dart';
import 'services/auth_service.dart';
import 'services/data_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
    );
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => DataService()),
      ],
      child: SupabaseConfig.isConfigured
          ? const EIbadahApp()
          : const _SupabaseNotConfiguredApp(),
    ),
  );
}

/// Dipaparkan jika pembangun belum mengisi URL/Anon Key Supabase di dalam
/// lib/supabase_config.dart. Ini mengelakkan ralat yang mengelirukan semasa
/// permulaan aplikasi.
class _SupabaseNotConfiguredApp extends StatelessWidget {
  const _SupabaseNotConfiguredApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'E-Ibadah',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.storage_outlined,
                      size: 56, color: AppColors.primary),
                  SizedBox(height: 16),
                  Text(
                    'Sambungan Pangkalan Data Belum Ditetapkan',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Sila isikan URL Projek dan Anon Key Supabase anda di '
                    'dalam fail lib/supabase_config.dart, kemudian jalankan '
                    'skrip supabase_schema.sql di Supabase SQL Editor. '
                    'Lihat README.md untuk arahan penuh.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
