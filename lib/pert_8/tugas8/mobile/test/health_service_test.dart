import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tabungku/services/health_service.dart';

void main() {
  group('cekServer', () {
    test('kasus 1: server dan database sehat (HTTP 200)', () async {
      final client = MockClient((req) async {
        expect(req.url.toString(), 'http://10.0.2.2:8000/health');
        return http.Response(
          jsonEncode({
            'status': 'ok',
            'waktu_server': '2026-10-24T08:00:00',
            'database': 'ok',
            'mysql_version': '8.4.3',
          }),
          200,
        );
      });

      final hasil = await cekServer(
        baseUrl: 'http://10.0.2.2:8000',
        client: client,
      );

      expect(hasil.statusCode, 200);
      expect(hasil.apiHidup, isTrue);
      expect(hasil.databaseSehat, isTrue);
      expect(hasil.status, 'ok');
      expect(hasil.database, 'ok');
      expect(hasil.mysqlVersion, '8.4.3');
      expect(hasil.waktuServer, '2026-10-24T08:00:00');
    });

    test('kasus 2: API hidup tetapi database mati (HTTP 503)', () async {
      final client = MockClient((req) async {
        expect(req.url.path, '/health');
        return http.Response(
          jsonEncode({
            'status': 'error',
            'waktu_server': '2026-10-24T08:05:00',
            'database': 'error',
            'mysql_version': null,
            'detail': 'Can\'t connect to MySQL server on \'mysql\'',
          }),
          503,
        );
      });

      final hasil = await cekServer(
        baseUrl: 'http://10.0.2.2:8000/',
        client: client,
      );

      expect(hasil.statusCode, 503);
      expect(hasil.apiHidup, isTrue);
      expect(hasil.databaseSehat, isFalse);
      expect(hasil.database, 'error');
      expect(hasil.mysqlVersion, isNull);
      expect(hasil.detail, contains('MySQL'));
    });

    test('kasus 3: server membalas kode status lain (HTTP 500)', () async {
      final client = MockClient((req) async {
        return http.Response('Internal Server Error', 500);
      });

      expect(
        () => cekServer(baseUrl: 'http://10.0.2.2:8000', client: client),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('500'),
          ),
        ),
      );
    });
  });
}
