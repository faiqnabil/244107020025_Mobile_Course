/// Utilitas untuk menyamarkan data sensitif sebelum log ditulis atau dibagikan.
class LogSanitizer {
  const LogSanitizer._();

  static const String redacted = '[REDACTED]';

  static final RegExp _bearerPattern = RegExp(
    r'(bearer\s+)[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );

  static final RegExp _jwtPattern = RegExp(
    r'\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b',
  );

  static final RegExp _secretPairPattern = RegExp(
    r'''\b(access[_-]?token|refresh[_-]?token|api[_-]?key|password|passwd|secret|session|cookie|authorization)\b(\s*[:=]\s*)("[^"]*"|'[^']*'|[^\s,;&]+)''',
    caseSensitive: false,
  );

  static final RegExp _sensitiveQueryPattern = RegExp(
    r'([?&](?:token|access_token|refresh_token|key|secret|signature)=)[^&#\s]+',
    caseSensitive: false,
  );

  static final RegExp _sensitiveKeyPattern = RegExp(
    r'^(access[_-]?token|refresh[_-]?token|api[_-]?key|token|password|passwd|secret|session|cookie|authorization)$',
    caseSensitive: false,
  );

  static final RegExp _emailPattern = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );

  static final RegExp _nikPattern = RegExp(r'\b\d{16}\b');

  static final RegExp _phonePattern = RegExp(
    r'(?:\+62|62|0)8[1-9][0-9]{6,10}\b',
  );

  /// Menyamarkan token, password, email, nomor HP, NIK, dan query sensitif.
  static String sanitize(String input) {
    var result = input;
    result = result.replaceAllMapped(
      _bearerPattern,
      (match) => '${match[1]}$redacted',
    );
    result = result.replaceAll(_jwtPattern, redacted);
    result = result.replaceAllMapped(
      _secretPairPattern,
      (match) => '${match[1]}${match[2]}$redacted',
    );
    result = result.replaceAllMapped(
      _sensitiveQueryPattern,
      (match) => '${match[1]}$redacted',
    );
    result = result.replaceAll(_emailPattern, '[EMAIL]');
    result = result.replaceAll(_nikPattern, '[NIK]');
    result = result.replaceAll(_phonePattern, '[PHONE]');
    return result;
  }

  /// Menyamarkan nilai field; field dengan nama sensitif selalu diredaksi.
  static String sanitizeField(String key, String? value) {
    if (_sensitiveKeyPattern.hasMatch(key)) {
      return redacted;
    }
    return sanitize(value ?? 'null');
  }

  static Map<String, String> sanitizeMap(Map<String, Object?> values) {
    return values.map(
      (key, value) => MapEntry(key, sanitizeField(key, value?.toString())),
    );
  }

  /// Menampilkan status token tanpa pernah membocorkan nilainya.
  static String redactToken(String? token) {
    if (token == null || token.isEmpty) {
      return '<tidak ada>';
    }
    return '*** (${token.length} karakter)';
  }
}
