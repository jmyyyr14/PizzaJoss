import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_config.dart';
import 'leaderboard_service.dart';

class MateriItem {
  const MateriItem({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.kelas,
    required this.fileUrl,
  });

  final String id;
  final String judul;
  final String deskripsi;
  final String kelas;
  final String fileUrl;

  factory MateriItem.fromJson(Map<String, dynamic> json) {
    return MateriItem(
      id: (json['id'] ?? '').toString(),
      judul: (json['judul'] ?? 'Materi Tanpa Judul').toString().trim(),
      deskripsi: (json['deskripsi'] ?? 'Tidak ada deskripsi').toString().trim(),
      kelas: (json['kelas'] ?? '').toString().trim(),
      fileUrl: (json['file_url'] ?? '').toString().trim(),
    );
  }
}

class MateriService {
  static String get _endpoint => '${AppConfig.apiBaseUrl}/api/materi';

  static Future<List<MateriItem>> fetchMateri() async {
    try {
      final response = await http
          .get(Uri.parse(_endpoint))
          .timeout(AppConfig.httpTimeout);

      if (response.statusCode != 200) {
        throw ApiException('Server mengembalikan status ${response.statusCode}.');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw const ApiException('Format data materi tidak valid.');
      }

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(MateriItem.fromJson)
          .toList();
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'Gagal memuat materi belajar. Periksa koneksi internet Anda.',
      );
    }
  }

  static bool isSafeWebUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return false;
    final hasValidScheme = uri.scheme == 'http' || uri.scheme == 'https';
    return hasValidScheme && uri.host.isNotEmpty;
  }
}
