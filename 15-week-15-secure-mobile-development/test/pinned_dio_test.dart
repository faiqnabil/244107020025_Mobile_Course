import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_campus_notes/data/pinned_dio.dart';

Future<Uint8List> _readBytes(String path) async =>
    Uint8List.fromList(await File(path).readAsBytes());

void main() {
  late HttpServer server;
  late int port;

  setUpAll(() async {
    // Pastikan tidak ada HttpOverrides dari test binding yang mencegat localhost.
    HttpOverrides.global = null;
    final context = SecurityContext()
      ..useCertificateChain('test/fixtures/server_cert.pem')
      ..usePrivateKey('test/fixtures/server_key.pem');
    server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      context,
    );
    port = server.port;
    server.listen((request) async {
      request.response.headers.contentType = ContentType.json;
      request.response.write('{"status":"ok"}');
      await request.response.close();
    });
  });

  tearDownAll(() async {
    await server.close(force: true);
  });

  test('menerima koneksi HTTPS dengan sertifikat dari CA yang dipin', () async {
    final caBytes = await _readBytes('assets/certs/demo_api_ca.pem');
    final dio = buildPinnedDio(
      caBytes,
      baseUrl: 'https://localhost:$port',
      timeout: const Duration(seconds: 5),
    );

    final response = await dio.get<Map<String, dynamic>>('/health');

    expect(response.statusCode, 200);
    expect(response.data?['status'], 'ok');
  });

  test('menolak sertifikat valid yang berasal dari CA tidak dipin', () async {
    final untrustedBytes = await _readBytes('test/fixtures/untrusted_ca.pem');
    final dio = buildPinnedDio(
      untrustedBytes,
      baseUrl: 'https://localhost:$port',
      timeout: const Duration(seconds: 5),
    );

    await expectLater(
      dio.get<Map<String, dynamic>>('/health'),
      throwsA(isA<DioException>()),
    );
  });

  test('menolak byte CA kosong', () {
    expect(() => buildPinnedDio(Uint8List(0)), throwsA(isA<ArgumentError>()));
  });
}
