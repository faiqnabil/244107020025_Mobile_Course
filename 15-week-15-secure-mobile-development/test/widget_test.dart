import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_campus_notes/app.dart';
import 'package:secure_campus_notes/data/session_controller.dart';
import 'package:secure_campus_notes/security/safe_logger.dart';

import 'support/fakes.dart';

void main() {
  SessionController buildController(
    FakeTokenStore store,
    FakeAuthRepository auth,
  ) {
    return SessionController(
      tokenStore: store,
      authRepository: auth,
      logger: SafeLogger(enabled: false),
    );
  }

  testWidgets(
    'alur login, refresh, dan logout tidak menampilkan token mentah',
    (tester) async {
      final store = FakeTokenStore();
      final auth = FakeAuthRepository(
        accessToken: 'access-token-rahasia-sekali',
        refreshToken: 'refresh-token-rahasia-sekali',
      );
      final controller = buildController(store, auth);

      await tester.pumpWidget(SecureCampusApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.text('Secure Campus Notes'), findsOneWidget);
      expect(find.byKey(const Key('loginButton')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('emailField')),
        'bukan-email',
      );
      await tester.enterText(find.byKey(const Key('passwordField')), '123');
      await tester.tap(find.byKey(const Key('loginButton')));
      await tester.pumpAndSettle();
      expect(find.text('Masukkan email yang valid.'), findsOneWidget);
      expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
      expect(auth.loginCalls, 0);

      await tester.enterText(
        find.byKey(const Key('emailField')),
        'mahasiswa@example.ac.id',
      );
      await tester.enterText(
        find.byKey(const Key('passwordField')),
        'P4ssword-rahasia',
      );
      await tester.tap(find.byKey(const Key('loginButton')));
      await tester.pumpAndSettle();

      expect(find.text('Sesi aktif'), findsOneWidget);
      expect(find.textContaining('access-token-rahasia-sekali'), findsNothing);
      expect(find.textContaining('refresh-token-rahasia-sekali'), findsNothing);
      expect(find.textContaining('*** ('), findsOneWidget);
      expect(find.text('Refresh berhasil: 0x'), findsOneWidget);

      await tester.tap(find.byKey(const Key('refreshButton')));
      await tester.pumpAndSettle();
      expect(find.text('Refresh berhasil: 1x'), findsOneWidget);
      expect(find.textContaining('access-token-rahasia-sekali'), findsNothing);
      expect(auth.refreshCalls, 1);

      await tester.tap(find.byKey(const Key('logoutButton')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('loginButton')), findsOneWidget);
      expect(store.storedAccess, isNull);
      expect(store.storedRefresh, isNull);
      expect(auth.revokeCalls, 1);
    },
  );

  testWidgets('memulihkan sesi dari secure store saat aplikasi dibuka', (
    tester,
  ) async {
    final store = FakeTokenStore(
      access: 'token-tersimpan',
      refresh: 'refresh-tersimpan',
    );
    final controller = buildController(store, FakeAuthRepository());

    await tester.pumpWidget(SecureCampusApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Sesi aktif'), findsOneWidget);
    expect(find.textContaining('token-tersimpan'), findsNothing);
  });
}
