import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.namaSiswa,
    required this.kelas,
    required this.tahunAjaran,
    required this.semester,
    required this.skorGameLevel1,
    required this.skorKuisLevel1,
    required this.skorGameLevel2,
    required this.skorKuisLevel2,
    required this.skorGameLevel3,
    required this.skorKuisLevel3,
  });

  final String namaSiswa;
  final String kelas;
  final String tahunAjaran;
  final String semester;
  final int skorGameLevel1;
  final int skorKuisLevel1;
  final int skorGameLevel2;
  final int skorKuisLevel2;
  final int skorGameLevel3;
  final int skorKuisLevel3;

  int get totalSkor =>
      skorGameLevel1 +
      skorKuisLevel1 +
      skorGameLevel2 +
      skorKuisLevel2 +
      skorGameLevel3 +
      skorKuisLevel3;

  static int _parseScore(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      namaSiswa: (json['nama_siswa'] ?? '').toString().trim(),
      kelas: (json['kelas'] ?? '').toString().trim(),
      tahunAjaran: (json['tahun_ajaran'] ?? '').toString().trim(),
      semester: (json['semester'] ?? '').toString().trim(),
      skorGameLevel1: _parseScore(json['skor_game_level1']),
      skorKuisLevel1: _parseScore(json['skor_kuis_level1']),
      skorGameLevel2: _parseScore(json['skor_game_level2']),
      skorKuisLevel2: _parseScore(json['skor_kuis_level2']),
      skorGameLevel3: _parseScore(json['skor_game_level3']),
      skorKuisLevel3: _parseScore(json['skor_kuis_level3']),
    );
  }
}

class LeaderboardService {
  static String get _endpoint => '${AppConfig.apiBaseUrl}/api/leaderboard';

  static Future<List<LeaderboardEntry>> fetchLeaderboard() async {
    try {
      final response = await http
          .get(Uri.parse(_endpoint))
          .timeout(AppConfig.httpTimeout);

      if (response.statusCode != 200) {
        throw ApiException('Server mengembalikan status ${response.statusCode}.');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw const ApiException('Format data peringkat tidak valid.');
      }

      final entries = decoded
          .whereType<Map<String, dynamic>>()
          .map(LeaderboardEntry.fromJson)
          .where((e) => e.namaSiswa.isNotEmpty)
          .toList()
        ..sort((a, b) => b.totalSkor.compareTo(a.totalSkor));

      return entries;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'Tidak dapat terhubung ke server peringkat. Periksa koneksi internet Anda.',
      );
    }
  }

  static Future<bool> submitLeaderboard({
    required String namaSiswa,
    required String kelas,
    required String tahunAjaran,
    required String semester,
    int? skorGameLevel1,
    int? skorKuisLevel1,
    int? waktuPengerjaanLevel1,
    int? skorGameLevel2,
    int? skorKuisLevel2,
    int? waktuPengerjaanLevel2,
    int? skorGameLevel3,
    int? skorKuisLevel3,
    int? waktuPengerjaanLevel3,
  }) async {
    final trimmedNama = namaSiswa.trim();
    final trimmedKelas = kelas.trim();
    if (trimmedNama.isEmpty || trimmedKelas.isEmpty) {
      return false;
    }

    final payload = <String, dynamic>{
      'nama_siswa': trimmedNama,
      'kelas': trimmedKelas,
      'tahun_ajaran': tahunAjaran.trim(),
      'semester': semester.trim(),
    };

    void addIfPresent(String key, int? value) {
      if (value != null && value >= 0) {
        payload[key] = value;
      }
    }

    addIfPresent('skor_game_level1', skorGameLevel1);
    addIfPresent('skor_kuis_level1', skorKuisLevel1);
    addIfPresent('waktu_pengerjaan_level1', waktuPengerjaanLevel1);
    addIfPresent('skor_game_level2', skorGameLevel2);
    addIfPresent('skor_kuis_level2', skorKuisLevel2);
    addIfPresent('waktu_pengerjaan_level2', waktuPengerjaanLevel2);
    addIfPresent('skor_game_level3', skorGameLevel3);
    addIfPresent('skor_kuis_level3', skorKuisLevel3);
    addIfPresent('waktu_pengerjaan_level3', waktuPengerjaanLevel3);

    try {
      final response = await http
          .post(
            Uri.parse(_endpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(AppConfig.httpTimeout);

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (_) {
      return false;
    }
  }
}
