import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:secure_campus_notes/config/app_config.dart';

void main() {
  group('AppConfig', () {
    test('hanya menerima URL HTTPS tanpa query/fragment', () {
      expect(AppConfig.isValidHttpsUrl('https://api.example.ac.id'), isTrue);
      expect(AppConfig.isValidHttpsUrl('http://api.example.ac.id'), isFalse);
      expect(
        AppConfig.isValidHttpsUrl('https://api.example.ac.id?x=1'),
        isFalse,
      );
      expect(AppConfig.isValidHttpsUrl('bukan-url'), isFalse);
    });
  });

  group('Hardening Android', () {
    late String manifest;
    late String networkConfig;
    late String mainActivity;
    late String gitignore;

    setUpAll(() {
      manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      networkConfig = File(
        'android/app/src/main/res/xml/network_security_config.xml',
      ).readAsStringSync();
      mainActivity = File(
        'android/app/src/main/kotlin/id/polinema/jti/secure_campus_notes/MainActivity.kt',
      ).readAsStringSync();
      gitignore = File('.gitignore').readAsStringSync();
    });

    test(
      'manifest menolak backup dan cleartext serta memakai network config',
      () {
        expect(manifest, contains('android:allowBackup="false"'));
        expect(manifest, contains('android:usesCleartextTraffic="false"'));
        expect(
          manifest,
          contains(
            'android:networkSecurityConfig="@xml/network_security_config"',
          ),
        );
        expect(manifest, contains('android:fullBackupContent="false"'));
      },
    );

    test(
      'network security config menolak cleartext dan hanya percaya CA sistem',
      () {
        expect(networkConfig, contains('cleartextTrafficPermitted="false"'));
        expect(networkConfig, contains('<certificates src="system"'));
        expect(networkConfig, isNot(contains('src="user"')));
      },
    );

    test('MainActivity mengaktifkan FLAG_SECURE', () {
      expect(mainActivity, contains('FLAG_SECURE'));
      expect(mainActivity, contains('window.setFlags'));
    });

    test('gitignore mengecualikan berkas rahasia dan keystore', () {
      for (final pattern in <String>[
        '.env',
        'key.properties',
        '*.jks',
        '*.keystore',
      ]) {
        expect(gitignore, contains(pattern));
      }
    });

    test('kode Dart tidak memakai SharedPreferences atau callback TLS longgar', () {
      final files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));

      for (final file in files) {
        final source = file.readAsStringSync();
        expect(
          source,
          isNot(contains('package:shared_preferences')),
          reason: 'SharedPreferences tidak boleh dipakai (${file.path})',
        );
        expect(
          source,
          isNot(
            matches(
              RegExp(r'badCertificateCallback\s*=\s*\([^)]*\)\s*=>\s*true'),
            ),
          ),
          reason:
              'Callback TLS tidak boleh menerima semua sertifikat (${file.path})',
        );
        expect(
          source,
          isNot(contains('print(')),
          reason: 'Gunakan SafeLogger, bukan print (${file.path})',
        );
      }
    });

    test('tidak ada API key atau password hardcoded di lib', () {
      final files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));

      final hardcodedSecret = RegExp(
        r'''(api[_-]?key|secret|password)\s*[:=]\s*['"][^'"]{4,}['"]''',
        caseSensitive: false,
      );

      for (final file in files) {
        final source = file.readAsStringSync();
        expect(
          hardcodedSecret.hasMatch(source),
          isFalse,
          reason: 'Indikasi rahasia hardcoded di ${file.path}',
        );
      }
    });
  });
}
