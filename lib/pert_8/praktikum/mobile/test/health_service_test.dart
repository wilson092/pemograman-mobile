import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'dart:convert';
import 'package:tabungku/services/health_service.dart';

void main() {
  test('cekServer membaca status dan waktu server', () async {
    final client = MockClient((req) async {
      expect(req.url.path, '/health');
      return http.Response(
        jsonEncode({'status': 'ok', 'waktu_server': '2026-10-24T08:00:00'}),
        200,
      );
    });
    final s = await cekServer(client: client);
    expect(s.status, 'ok');
  });
}
