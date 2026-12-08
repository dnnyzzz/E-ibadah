/// Tetapan untuk ciri Kecerdasan Buatan (AI) dalam E-Ibadah.
///
/// 1. Pose Estimation (semakan pergerakan solat) - menggunakan pakej
///    google_mlkit_pose_detection yang berjalan TERUS di dalam telefon
///    (on-device). TIADA kunci API diperlukan untuk ciri ini.
///
/// 2. Speech-to-Text (semakan bacaan doa) - menggunakan OpenAI Whisper API.
///    Kunci API TIDAK disimpan dalam kod. Ia diberikan semasa build:
///
///    flutter run --dart-define=OPENAI_KEY=kunci_anda
///    flutter build apk --release --dart-define=OPENAI_KEY=kunci_anda
///    flutter build web --release --dart-define=OPENAI_KEY=kunci_anda
///
///    Untuk production, panggil OpenAI melalui Supabase Edge Function
///    supaya kunci kekal di server.
class AiConfig {
  static const String openAiApiKey =
      String.fromEnvironment('OPENAI_KEY', defaultValue: '');

  static bool get isSpeechAiConfigured => openAiApiKey.isNotEmpty;

  static const String whisperEndpoint =
      'https://api.openai.com/v1/audio/transcriptions';
}
