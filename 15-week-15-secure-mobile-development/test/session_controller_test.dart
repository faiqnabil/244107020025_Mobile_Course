import 'package:flutter_test/flutter_test.dart';
import 'package:secure_campus_notes/data/session_controller.dart';
import 'package:secure_campus_notes/security/safe_logger.dart';

import 'support/fakes.dart';

void main() {
  late FakeTokenStore tokenStore;
  late FakeAuthRepository auth;
  late List<String> logs;
  late SessionController controller;

  setUp(() {
    tokenStore = FakeTokenStore();
    auth = FakeAuthRepository(
      accessToken: 'akses-rahasia-123',
      refreshToken: 'refresh-rahasia-456',
    );
    logs = <String>[];
    controller = SessionController(
      tokenStore: tokenStore,
      authRepository: auth,
      logger: SafeLogger(enabled: true, sink: logs.add),
    );
  });

  test('restoreSession memuat token yang valid', () async {
    await tokenStore.save(access: 'akses-lama', refresh: 'refresh-lama');
    await controller.restoreSession();
    expect(controller.isAuthenticated, isTrue);
    expect(controller.accessTokenPreview, '*** (10 karakter)');
    expect(controller.accessTokenPreview, isNot(contains('akses-lama')));
  });

  test('restoreSession membersihkan token parsial', () async {
    await tokenStore.save(access: 'akses-saja', refresh: 'x');
    await tokenStore.clear();
    await tokenStore.save(access: 'akses-yatim', refresh: '');
    await controller.restoreSession();
    expect(controller.isAuthenticated, isFalse);
    expect(tokenStore.storedAccess, isNull);
  });

  test(
    'login menolak email dan password tidak valid tanpa memanggil repo',
    () async {
      expect(
        await controller.login(email: 'bukan-email', password: '12345678'),
        isFalse,
      );
      expect(auth.loginCalls, 0);
      expect(controller.message, 'Format email tidak valid.');

      expect(
        await controller.login(email: 'user@example.ac.id', password: 'pendek'),
        isFalse,
      );
      expect(auth.loginCalls, 0);
      expect(controller.message, 'Kata sandi minimal 8 karakter.');
    },
  );

  test('login menyimpan token dan log tidak membocorkan kredensial', () async {
    final ok = await controller.login(
      email: 'mahasiswa@example.ac.id',
      password: 'P4ssword-rahasia',
    );

    expect(ok, isTrue);
    expect(controller.isAuthenticated, isTrue);
    expect(tokenStore.storedAccess, 'akses-rahasia-123');
    expect(tokenStore.storedRefresh, 'refresh-rahasia-456');
    expect(controller.accessTokenPreview, isNot(contains('rahasia')));

    final allLogs = logs.join('\n');
    expect(allLogs, isNot(contains('mahasiswa@example.ac.id')));
    expect(allLogs, isNot(contains('akses-rahasia-123')));
    expect(allLogs, isNot(contains('refresh-rahasia-456')));
    expect(allLogs, isNot(contains('P4ssword-rahasia')));
  });

  test('refresh sukses merotasi token dan menyimpannya', () async {
    await controller.login(
      email: 'mahasiswa@example.ac.id',
      password: 'P4ssword-rahasia',
    );

    final ok = await controller.refreshSession();

    expect(ok, isTrue);
    expect(controller.refreshCount, 1);
    expect(tokenStore.storedAccess, isNot('akses-rahasia-123'));
    expect(tokenStore.storedRefresh, isNot('refresh-rahasia-456'));
    expect(await tokenStore.readAccess(), tokenStore.storedAccess);
  });

  test('refresh gagal menghapus token dan mengakhiri sesi', () async {
    await controller.login(
      email: 'mahasiswa@example.ac.id',
      password: 'P4ssword-rahasia',
    );
    auth.failRefresh = true;

    final ok = await controller.refreshSession();

    expect(ok, isFalse);
    expect(controller.isAuthenticated, isFalse);
    expect(tokenStore.storedAccess, isNull);
    expect(tokenStore.storedRefresh, isNull);
    expect(controller.message, contains('Sesi berakhir'));
  });

  test('refresh tanpa refresh token membersihkan sesi', () async {
    await controller.logout();
    final ok = await controller.refreshSession();
    expect(ok, isFalse);
    expect(controller.isAuthenticated, isFalse);
    expect(tokenStore.storedAccess, isNull);
  });

  test('logout mencabut token di server dan menghapus token lokal', () async {
    await controller.login(
      email: 'mahasiswa@example.ac.id',
      password: 'P4ssword-rahasia',
    );

    await controller.logout();

    expect(auth.revokeCalls, 1);
    expect(controller.isAuthenticated, isFalse);
    expect(tokenStore.storedAccess, isNull);
    expect(tokenStore.storedRefresh, isNull);
  });

  test(
    'logout tetap menghapus token lokal walau revoke server gagal',
    () async {
      await controller.login(
        email: 'mahasiswa@example.ac.id',
        password: 'P4ssword-rahasia',
      );
      auth.failRevoke = true;

      await controller.logout();

      expect(controller.isAuthenticated, isFalse);
      expect(tokenStore.storedAccess, isNull);
      expect(tokenStore.storedRefresh, isNull);
    },
  );
}
