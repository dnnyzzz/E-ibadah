import 'package:supabase_flutter/supabase_flutter.dart';

/// Tetapan sambungan Supabase.
///
/// GANTIKAN dua nilai di bawah dengan URL Projek dan Anon Key Supabase anda
/// sendiri (boleh didapati di Project Settings > API dalam papan pemuka
/// Supabase). Jangan gunakan Service Role Key di dalam aplikasi Flutter.
class SupabaseConfig {
  static const String url = 'https://hluncjswvaasdkeqccsw.supabase.co';
  static const String anonKey =
      'sb_publishable_UmTfMau9UVdNrxks9Tq7kw_dLtZQ4Qr';

  static bool get isConfigured =>
      url != 'https://YOUR-PROJECT.supabase.co' &&
      anonKey != 'YOUR-SUPABASE-ANON-KEY' &&
      url.isNotEmpty &&
      anonKey.isNotEmpty;
}

/// Jalan pintas untuk mengakses klien Supabase di mana-mana bahagian aplikasi.
SupabaseClient get supabase => Supabase.instance.client;
