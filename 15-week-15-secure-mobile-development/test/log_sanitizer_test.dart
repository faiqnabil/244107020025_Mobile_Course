import 'package:flutter_test/flutter_test.dart';
import 'package:secure_campus_notes/security/log_sanitizer.dart';
import 'package:secure_campus_notes/security/safe_logger.dart';

void main() {
  group('LogSanitizer', () {
    test('mempertahankan teks yang tidak sensitif', () {
      expect(
        LogSanitizer.sanitize('token_refreshed count=1'),
        'token_refreshed count=1',
      );
    });

    test('menyamarkan JWT, bearer, dan pasangan rahasia', () {
      const raw =
          'Authorization: Bearer abc.def.ghi '
          'jwt=eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjMifQ.c2lnbmF0dXJl '
          'password: P4ssword! api_key=AKIA123456 access_token=tok-123';
      final safe = LogSanitizer.sanitize(raw);

      expect(safe, isNot(contains('abc.def.ghi')));
      expect(safe, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(safe, isNot(contains('P4ssword!')));
      expect(safe, isNot(contains('AKIA123456')));
      expect(safe, isNot(contains('tok-123')));
      expect(safe, contains(LogSanitizer.redacted));
    });

    test('menyamarkan email, NIK, nomor HP, dan query bertanda tangan', () {
      const raw =
          'user mahasiswa@example.ac.id NIK 2441070200250250 '
          'HP 081234567890 '
          'https://api.example.ac.id/file?token=secret-token&sig=abc';
      final safe = LogSanitizer.sanitize(raw);

      expect(safe, isNot(contains('mahasiswa@example.ac.id')));
      expect(safe, contains('[EMAIL]'));
      expect(safe, isNot(contains('2441070200250250')));
      expect(safe, contains('[NIK]'));
      expect(safe, isNot(contains('081234567890')));
      expect(safe, contains('[PHONE]'));
      expect(safe, isNot(contains('secret-token')));
      expect(safe, contains('token=[REDACTED]'));
    });

    test('sanitizeMap menyamarkan seluruh value', () {
      final safe = LogSanitizer.sanitizeMap(<String, Object?>{
        'email': 'dosen@example.ac.id',
        'token': 'bearer-secret',
        'count': 2,
      });
      expect(safe['email'], '[EMAIL]');
      expect(safe['token'], LogSanitizer.redacted);
      expect(safe['count'], '2');
    });

    test('redactToken tidak pernah mengembalikan nilai token', () {
      expect(LogSanitizer.redactToken(null), '<tidak ada>');
      expect(LogSanitizer.redactToken(''), '<tidak ada>');
      final redacted = LogSanitizer.redactToken('rahasia-panjang-123');
      expect(redacted, '*** (19 karakter)');
      expect(redacted, isNot(contains('rahasia')));
    });
  });

  group('SafeLogger', () {
    test('tidak menulis apa pun saat disabled (release)', () {
      final lines = <String>[];
      final logger = SafeLogger(enabled: false, sink: lines.add);
      logger.info('login_success', fields: <String, Object?>{'password': 'x'});
      expect(lines, isEmpty);
    });

    test('meredaksi pesan dan field sebelum dikirim ke sink', () {
      final lines = <String>[];
      final logger = SafeLogger(enabled: true, sink: lines.add);
      logger.info(
        'login email=user@example.ac.id token=eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIn0.sig',
        fields: <String, Object?>{'password': 'P4ssword!', 'attempt': 1},
      );
      expect(lines, hasLength(1));
      expect(lines.single, isNot(contains('user@example.ac.id')));
      expect(lines.single, isNot(contains('P4ssword!')));
      expect(lines.single, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(lines.single, contains('[EMAIL]'));
      expect(lines.single, contains(LogSanitizer.redacted));
    });
  });
}
