import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import '../ai_config.dart';

/// Menghantar fail audio kepada OpenAI Whisper untuk transkripsi
/// (audio -> teks), kemudian membandingkan hasilnya dengan teks bacaan
/// sebenar untuk memberi maklum balas kepada pelajar.
class SpeechService {
  Future<String> transcribe(String filePath, {String language = 'ar'}) async {
    if (!AiConfig.isSpeechAiConfigured) {
      throw Exception(
          'Kunci API OpenAI belum ditetapkan di lib/ai_config.dart.');
    }

    final request =
        http.MultipartRequest('POST', Uri.parse(AiConfig.whisperEndpoint));
    request.headers['Authorization'] = 'Bearer ${AiConfig.openAiApiKey}';
    request.fields['model'] = 'whisper-1';
    request.fields['language'] = language;
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode != 200) {
      throw Exception(
          'Ralat Whisper API (${response.statusCode}): ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return (data['text'] as String? ?? '').trim();
  }

  /// Skor persamaan mudah (0-100) antara teks yang didengar AI dan teks
  /// bacaan sebenar, berdasarkan jarak Levenshtein yang dinormalisasi.
  /// Ini adalah anggaran ringkas sahaja, bukan penilaian tajwid sebenar.
  int similarityScore(String heard, String expected) {
    final a = _normalize(heard);
    final b = _normalize(expected);
    if (a.isEmpty || b.isEmpty) return 0;

    final distance = _levenshtein(a, b);
    final maxLen = math.max(a.length, b.length);
    final similarity = 1 - (distance / maxLen);
    return (similarity.clamp(0, 1) * 100).round();
  }

  String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  int _levenshtein(String a, String b) {
    final m = a.length;
    final n = b.length;
    final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));

    for (int i = 0; i <= m; i++) {
      dp[i][0] = i;
    }
    for (int j = 0; j <= n; j++) {
      dp[0][j] = j;
    }

    for (int i = 1; i <= m; i++) {
      for (int j = 1; j <= n; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        dp[i][j] = [
          dp[i - 1][j] + 1,
          dp[i][j - 1] + 1,
          dp[i - 1][j - 1] + cost,
        ].reduce(math.min);
      }
    }
    return dp[m][n];
  }
}
