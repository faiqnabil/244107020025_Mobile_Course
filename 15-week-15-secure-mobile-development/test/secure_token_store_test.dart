import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage/test/test_flutter_secure_storage_platform.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_campus_notes/security/secure_token_store.dart';

void main() {
  late Map<String, String> backing;

  setUp(() {
    backing = <String, String>{};
    FlutterSecureStoragePlatform.instance = TestFlutterSecureStoragePlatform(
      backing,
    );
  });

  test('menyimpan dan membaca access serta refresh token', () async {
    final store = SecureTokenStore();
    await store.save(access: 'access-demo', refresh: 'refresh-demo');

    expect(await store.readAccess(), 'access-demo');
    expect(await store.readRefresh(), 'refresh-demo');
    expect(
      backing.keys,
      containsAll(<String>[
        SecureTokenStore.accessKey,
        SecureTokenStore.refreshKey,
      ]),
    );
  });

  test('clear menghapus kedua token tanpa menghapus key lain', () async {
    backing['preferensi_non_sensitif'] = 'tema-gelap';
    final store = SecureTokenStore();
    await store.save(access: 'a', refresh: 'r');

    await store.clear();

    expect(await store.readAccess(), isNull);
    expect(await store.readRefresh(), isNull);
    expect(backing['preferensi_non_sensitif'], 'tema-gelap');
  });

  test('opsi platform eksplisit memakai AndroidOptions dan IOSOptions', () {
    expect(SecureTokenStore.defaultStorage.aOptions, isA<AndroidOptions>());
    expect(SecureTokenStore.defaultStorage.iOptions, isA<IOSOptions>());
    expect(
      SecureTokenStore.defaultStorage.iOptions.accessibility,
      KeychainAccessibility.first_unlock_this_device,
    );
  });
}
