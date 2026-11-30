import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class StatusServer {
  final String status;
  final String waktuServer;
  final String database;
  final String? mysqlVersion;
  final String? detail;
  final int statusCode;
  final Duration latensi;

  const StatusServer({
    required this.status,
    required this.waktuServer,
    required this.database,
    this.mysqlVersion,
    this.detail,
    required this.statusCode,
    required this.latensi,
  });

  /// API dianggap hidup apabila membalas 200 (sehat) atau 503 (database mati).
  bool get apiHidup => statusCode == 200 || statusCode == 503;

  /// Database dianggap sehat hanya jika HTTP 200 dan field database == 'ok'.
  bool get databaseSehat => statusCode == 200 && database == 'ok';
}

/// Memanggil GET /health dan membedakan kondisi sehat (200),
/// API hidup tetapi database mati (503), serta kode galat lain.
Future<StatusServer> cekServer({
  String? baseUrl,
  http.Client? client,
}) async {
  final c = client ?? http.Client();
  final targetBase = normalisasiUrlApi(baseUrl ?? apiUrl);
  final jam = Stopwatch()..start();

  try {
    final res = await c.get(Uri.parse('$targetBase/health')).timeout(batasWaktu);
    jam.stop();

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return StatusServer(
        status: (data['status'] as String?) ?? 'ok',
        waktuServer: (data['waktu_server'] as String?) ?? '-',
        database: (data['database'] as String?) ?? 'ok',
        mysqlVersion: data['mysql_version']?.toString(),
        detail: data['detail']?.toString(),
        statusCode: 200,
        latensi: jam.elapsed,
      );
    }

    if (res.statusCode == 503) {
      Map<String, dynamic> data = {};
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
      } catch (_) {
        // Fallback jika body 503 bukan JSON valid
      }

      return StatusServer(
        status: (data['status'] as String?) ?? 'error',
        waktuServer: (data['waktu_server'] as String?) ?? '-',
        database: (data['database'] as String?) ?? 'error',
        mysqlVersion: data['mysql_version']?.toString(),
        detail: data['detail']?.toString() ?? 'Database tidak dapat dihubungi',
        statusCode: 503,
        latensi: jam.elapsed,
      );
    }

    throw Exception('Server membalas kode ${res.statusCode}');
  } finally {
    if (client == null) c.close();
  }
}
