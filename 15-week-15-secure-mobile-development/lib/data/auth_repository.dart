import 'dart:math';

import 'package:dio/dio.dart';

class AuthSession {
  const AuthSession({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => 'AuthException: $message';
}

abstract interface class AuthRepository {
  Future<AuthSession> login({required String email, required String password});
  Future<AuthSession> refresh(String refreshToken);
  Future<void> revoke(String refreshToken);
}

/// Repository HTTP berbasis Dio yang sudah dipasangi certificate pinning.
class HttpAuthRepository implements AuthRepository {
  HttpAuthRepository(this._dio);

  final Dio _dio;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: <String, String>{'email': email, 'password': password},
      );
      return _parseSession(response.data);
    } on DioException {
      throw const AuthException('Login gagal. Periksa kredensial Anda.');
    }
  }

  @override
  Future<AuthSession> refresh(String refreshToken) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: <String, String>{'refresh_token': refreshToken},
      );
      return _parseSession(response.data);
    } on DioException {
      throw const AuthException('Sesi tidak dapat diperpanjang.');
    }
  }

  @override
  Future<void> revoke(String refreshToken) async {
    try {
      await _dio.post<void>(
        '/auth/logout',
        data: <String, String>{'refresh_token': refreshToken},
      );
    } on DioException {
      throw const AuthException('Pencabutan sesi di server gagal.');
    }
  }

  AuthSession _parseSession(Map<String, dynamic>? data) {
    final access = data?['access_token'] ?? data?['accessToken'];
    final refresh = data?['refresh_token'] ?? data?['refreshToken'];
    if (access is! String ||
        refresh is! String ||
        access.isEmpty ||
        refresh.isEmpty) {
      throw const AuthException('Respons autentikasi tidak valid.');
    }
    return AuthSession(accessToken: access, refreshToken: refresh);
  }
}

/// Repository demo lokal agar aplikasi dapat dijalankan tanpa backend.
///
/// Tidak ada kredensial produksi yang tertanam; token dibuat acak di memori
/// dan tetap disimpan melalui [TokenStore] (secure storage) oleh controller.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  int _counter = 0;

  String _issueToken(String prefix) {
    final randomPart = List<String>.generate(
      24,
      (_) => _random.nextInt(16).toRadixString(16),
    ).join();
    return '$prefix.${++_counter}.$randomPart';
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (email.trim().isEmpty || password.isEmpty) {
      throw const AuthException('Email dan kata sandi wajib diisi.');
    }
    return AuthSession(
      accessToken: _issueToken('demo_access'),
      refreshToken: _issueToken('demo_refresh'),
    );
  }

  @override
  Future<AuthSession> refresh(String refreshToken) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!refreshToken.startsWith('demo_refresh.')) {
      throw const AuthException(
        'Refresh token tidak valid atau sudah dicabut.',
      );
    }
    return AuthSession(
      accessToken: _issueToken('demo_access'),
      refreshToken: _issueToken('demo_refresh'),
    );
  }

  @override
  Future<void> revoke(String refreshToken) async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}
