import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../config/app_config.dart';

/// Membangun Dio yang hanya mempercayai CA yang dipin.
///
/// `withTrustedRoots: false` mematikan trust store sistem sehingga sertifikat
/// publik yang valid tetapi tidak dipin tetap ditolak. Callback sertifikat
/// buruk selalu mengembalikan `false` (tidak ada fallback ke HTTP/TLS longgar).
Dio buildPinnedDio(
  Uint8List pinnedCaBytes, {
  String? baseUrl,
  Duration timeout = const Duration(seconds: 15),
}) {
  if (pinnedCaBytes.isEmpty) {
    throw ArgumentError.value(
      pinnedCaBytes,
      'pinnedCaBytes',
      'CA tidak boleh kosong',
    );
  }

  final securityContext = SecurityContext(withTrustedRoots: false)
    ..setTrustedCertificatesBytes(pinnedCaBytes);

  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
      connectTimeout: timeout,
      sendTimeout: timeout,
      receiveTimeout: timeout,
      headers: const <String, String>{'Accept': 'application/json'},
    ),
  );

  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () {
      return HttpClient(context: securityContext)
        ..connectionTimeout = timeout
        ..badCertificateCallback = (_, _, _) => false;
    },
  );

  return dio;
}
