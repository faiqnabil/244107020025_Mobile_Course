import 'package:flutter/foundation.dart';

import '../security/log_sanitizer.dart';
import '../security/safe_logger.dart';
import '../security/secure_token_store.dart';
import 'auth_repository.dart';

/// Mengatur siklus hidup sesi: login, refresh, logout, dan pembersihan token.
class SessionController extends ChangeNotifier {
  SessionController({
    required this.tokenStore,
    required this.authRepository,
    SafeLogger? logger,
  }) : _logger = logger ?? SafeLogger();

  final TokenStore tokenStore;
  final AuthRepository authRepository;
  final SafeLogger _logger;

  String? _accessToken;
  bool _isAuthenticated = false;
  bool _isBusy = false;
  String? _message;
  int _refreshCount = 0;

  bool get isAuthenticated => _isAuthenticated;
  bool get isBusy => _isBusy;
  String? get message => _message;
  int get refreshCount => _refreshCount;

  /// Hanya panjang token yang ditampilkan; nilainya tidak pernah diekspos ke UI.
  String get accessTokenPreview => LogSanitizer.redactToken(_accessToken);

  Future<void> restoreSession() async {
    final access = await tokenStore.readAccess();
    final refresh = await tokenStore.readRefresh();
    final hasAccess = access != null && access.isNotEmpty;
    final hasRefresh = refresh != null && refresh.isNotEmpty;
    if (!hasAccess || !hasRefresh) {
      await tokenStore.clear();
      _accessToken = null;
      _isAuthenticated = false;
    } else {
      _accessToken = access;
      _isAuthenticated = true;
    }
    _logger.info(
      'session_restored',
      fields: <String, Object?>{'authenticated': _isAuthenticated},
    );
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    if (_isBusy) {
      return false;
    }
    final normalizedEmail = email.trim();
    if (!_isValidEmail(normalizedEmail)) {
      _message = 'Format email tidak valid.';
      notifyListeners();
      return false;
    }
    if (password.length < 8) {
      _message = 'Kata sandi minimal 8 karakter.';
      notifyListeners();
      return false;
    }

    _isBusy = true;
    notifyListeners();
    try {
      final session = await authRepository.login(
        email: normalizedEmail,
        password: password,
      );
      await _persist(session);
      _isAuthenticated = true;
      _refreshCount = 0;
      _message = null;
      _logger.info(
        'login_success',
        fields: <String, Object?>{'email': normalizedEmail},
      );
      return true;
    } on AuthException catch (error) {
      _isAuthenticated = false;
      _accessToken = null;
      _message = error.message;
      _logger.info(
        'login_failed',
        fields: <String, Object?>{'reason': error.message},
      );
      return false;
    } catch (_) {
      _isAuthenticated = false;
      _accessToken = null;
      _message = 'Login gagal. Silakan coba lagi.';
      _logger.info(
        'login_failed',
        fields: <String, Object?>{'reason': 'unexpected_error'},
      );
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Mensimulasikan alur 401: refresh token dirotasi, atau sesi dibersihkan.
  Future<bool> refreshSession() async {
    if (_isBusy) {
      return false;
    }
    final refreshToken = await tokenStore.readRefresh();
    if (refreshToken == null || refreshToken.isEmpty) {
      _message = 'Sesi berakhir. Silakan masuk kembali.';
      await _clearSession();
      _logger.info('session_expired_no_refresh');
      return false;
    }

    _isBusy = true;
    notifyListeners();
    try {
      final session = await authRepository.refresh(refreshToken);
      await _persist(session);
      _isAuthenticated = true;
      _refreshCount += 1;
      _message = 'Token berhasil diperbarui.';
      _logger.info('token_refreshed');
      return true;
    } on AuthException catch (error) {
      _message = 'Sesi berakhir: ${error.message}';
      await _clearSession();
      _logger.info(
        'refresh_failed',
        fields: <String, Object?>{'reason': error.message},
      );
      return false;
    } catch (_) {
      _message = 'Sesi berakhir. Silakan masuk kembali.';
      await _clearSession();
      _logger.info(
        'refresh_failed',
        fields: <String, Object?>{'reason': 'unexpected_error'},
      );
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    final refreshToken = await tokenStore.readRefresh();
    try {
      if (refreshToken != null) {
        await authRepository.revoke(refreshToken);
      }
    } catch (_) {
      // Pencabutan server gagal tidak boleh membuat token lokal tertinggal.
      _logger.info('logout_revoke_failed');
    } finally {
      _message = 'Anda telah keluar.';
      await _clearSession();
      _logger.info('logout_completed');
    }
  }

  Future<void> _persist(AuthSession session) async {
    await tokenStore.save(
      access: session.accessToken,
      refresh: session.refreshToken,
    );
    _accessToken = session.accessToken;
  }

  Future<void> _clearSession() async {
    await tokenStore.clear();
    _accessToken = null;
    _isAuthenticated = false;
    _refreshCount = 0;
    notifyListeners();
  }

  static bool _isValidEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
  }
}
