import 'package:flutter_test/flutter_test.dart';
import 'package:week_14_deployment_monitoring/services/log_sanitizer.dart';

void main() {
  group('LogSanitizer', () {
    test('redacts emails, bearer tokens, JWTs, phones, and 16-digit IDs', () {
      const rawLog =
          'User tester@example.com with NIK 3507012345678901 and phone 081234567890 '
          'sent Bearer abc.def-123 and jwt eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.sig '
          'to https://internal.local/api?token=secret999 password=myPass123';

      final sanitized = LogSanitizer.sanitize(rawLog);

      expect(sanitized, contains('[REDACTED_EMAIL]'));
      expect(sanitized, contains('[REDACTED_ID]'));
      expect(sanitized, contains('[REDACTED_PHONE]'));
      expect(sanitized, contains('Bearer [REDACTED_TOKEN]'));
      expect(sanitized, contains('[REDACTED_JWT]'));
      expect(sanitized, contains('token=[REDACTED]'));
      expect(sanitized, contains('password=[REDACTED]'));
      expect(sanitized, isNot(contains('tester@example.com')));
      expect(sanitized, isNot(contains('3507012345678901')));
      expect(sanitized, isNot(contains('081234567890')));
      expect(sanitized, isNot(contains('secret999')));
      expect(sanitized, isNot(contains('myPass123')));
    });

    test('containsPii detects sensitive data and ignores generic text', () {
      expect(LogSanitizer.containsPii('Email: mhs@polinema.ac.id'), isTrue);
      expect(LogSanitizer.containsPii('HP: +628123456789'), isTrue);
      expect(LogSanitizer.containsPii('token=xyz123'), isTrue);
      expect(
        LogSanitizer.containsPii('Navigasi halaman utama berjalan lancar'),
        isFalse,
      );
    });

    test('sanitizeParameters removes sensitive keys and keeps safe fields', () {
      final cleaned = LogSanitizer.sanitizeParameters({
        'screen_name': 'home',
        'category': 'stability',
        'email': 'secret@example.com',
        'user_id': '244107020025',
        'token': 'abc123',
        'note': 'Error from admin@example.com',
      });

      expect(cleaned['screen_name'], equals('home'));
      expect(cleaned['category'], equals('stability'));
      expect(cleaned['note'], equals('Error from [REDACTED_EMAIL]'));
      expect(cleaned.containsKey('email'), isFalse);
      expect(cleaned.containsKey('user_id'), isFalse);
      expect(cleaned.containsKey('token'), isFalse);
    });
  });
}
