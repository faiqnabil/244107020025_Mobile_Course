/// Utility to redact credentials, PII, and sensitive tokens from logs and analytics.
class LogSanitizer {
  LogSanitizer._();

  static final RegExp _emailRegex = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );

  static final RegExp _bearerTokenRegex = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );

  static final RegExp _jwtRegex = RegExp(
    r'\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b',
  );

  static final RegExp _secretPairRegex = RegExp(
    r'\b(token|api[_-]?key|password|passwd|secret|auth|authorization)\s*[:=]\s*[^\s,;]+',
    caseSensitive: false,
  );

  static final RegExp _phoneRegex = RegExp(
    r'(?:\+62|62|0)8[1-9][0-9\- ]{6,13}',
  );

  static final RegExp _nikRegex = RegExp(r'\b\d{16}\b');

  static final RegExp _urlQueryTokenRegex = RegExp(
    r'([?&](?:token|key|secret|auth|password)=)[^&\s]+',
    caseSensitive: false,
  );

  static const Set<String> _sensitiveKeys = {
    'email',
    'phone',
    'phone_number',
    'token',
    'password',
    'secret',
    'auth',
    'authorization',
    'user_id',
    'userid',
    'nik',
    'api_key',
  };

  /// Returns true when [input] appears to contain PII or credentials.
  static bool containsPii(String input) {
    return _emailRegex.hasMatch(input) ||
        _bearerTokenRegex.hasMatch(input) ||
        _jwtRegex.hasMatch(input) ||
        _secretPairRegex.hasMatch(input) ||
        _phoneRegex.hasMatch(input) ||
        _nikRegex.hasMatch(input) ||
        _urlQueryTokenRegex.hasMatch(input);
  }

  /// Redacts emails, tokens, passwords, phone numbers, and 16-digit IDs.
  static String sanitize(String input) {
    var output = input;
    output = output.replaceAll(_bearerTokenRegex, 'Bearer [REDACTED_TOKEN]');
    output = output.replaceAll(_jwtRegex, '[REDACTED_JWT]');
    output = output.replaceAllMapped(
      _secretPairRegex,
      (match) => '${match.group(1)}=[REDACTED]',
    );
    output = output.replaceAllMapped(
      _urlQueryTokenRegex,
      (match) => '${match.group(1)}[REDACTED]',
    );
    output = output.replaceAll(_emailRegex, '[REDACTED_EMAIL]');
    output = output.replaceAll(_phoneRegex, '[REDACTED_PHONE]');
    output = output.replaceAll(_nikRegex, '[REDACTED_ID]');
    return output;
  }

  /// Strips sensitive keys and sanitizes string values for Analytics parameters.
  static Map<String, Object> sanitizeParameters(
    Map<String, Object> parameters,
  ) {
    final sanitized = <String, Object>{};
    for (final entry in parameters.entries) {
      final normalizedKey = entry.key.trim().toLowerCase();
      if (_sensitiveKeys.contains(normalizedKey)) {
        continue;
      }
      final value = entry.value;
      sanitized[entry.key] = value is String ? sanitize(value) : value;
    }
    return sanitized;
  }
}
