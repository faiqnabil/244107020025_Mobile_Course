import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week_14_deployment_monitoring/main.dart';
import 'package:week_14_deployment_monitoring/monitoring/monitoring_service.dart';

Future<void> _scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan kandidat beta dan status monitoring offline', (
    tester,
  ) async {
    final service = OfflineMonitoringService(
      unavailableReason: 'config_missing',
    );

    await tester.pumpWidget(
      Week14App(monitoring: service, showDiagnostics: true),
    );

    expect(find.text('Week 14 Beta Monitor'), findsOneWidget);
    expect(find.text('Versi aplikasi: 1.0.0 (build 2)'), findsOneWidget);
    expect(
      find.text('Demo lokal (Firebase belum dikonfigurasi)'),
      findsOneWidget,
    );

    final emptyEventText = find.text('Belum ada event tercatat.');
    await tester.scrollUntilVisible(
      emptyEventText,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(emptyEventText, findsOneWidget);
  });

  testWidgets('menolak masukan yang memuat PII atau kredensial', (
    tester,
  ) async {
    final service = OfflineMonitoringService();

    await tester.pumpWidget(
      Week14App(monitoring: service, showDiagnostics: false),
    );

    await tester.enterText(
      find.byKey(const Key('feedback_field')),
      'Hubungi saya di student@example.com',
    );
    await _scrollAndTap(tester, find.byKey(const Key('send_feedback_button')));

    expect(find.textContaining('Masukan ditolak'), findsOneWidget);
    expect(service.localEvents, isEmpty);
  });

  testWidgets(
    'masukan non-sensitif mencatat event tanpa mengirim isi formulir dan membersihkan field',
    (tester) async {
      final service = OfflineMonitoringService();

      await tester.pumpWidget(
        Week14App(monitoring: service, showDiagnostics: false),
      );

      const feedback = 'Navigasi berjalan lancar di build beta';
      await tester.enterText(find.byKey(const Key('feedback_field')), feedback);
      await _scrollAndTap(
        tester,
        find.byKey(const Key('send_feedback_button')),
      );

      expect(service.localEvents, hasLength(1));
      final event = service.localEvents.first;
      expect(event.name, 'beta_feedback_sent');
      expect(event.parameters, {'screen_name': 'home'});
      expect(event.parameters.toString(), isNot(contains('Navigasi')));
      expect(find.byKey(const Key('send_test_error_button')), findsNothing);

      final eventRow = find.text('beta_feedback_sent {screen_name=home}');
      await tester.scrollUntilVisible(
        eventRow,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(eventRow, findsOneWidget);

      final field = tester.widget<TextField>(
        find.byKey(const Key('feedback_field')),
      );
      expect(field.controller?.text, isEmpty);
    },
  );

  testWidgets('masukan kosong tidak mencatat event', (tester) async {
    final service = OfflineMonitoringService();

    await tester.pumpWidget(
      Week14App(monitoring: service, showDiagnostics: false),
    );

    await _scrollAndTap(tester, find.byKey(const Key('send_feedback_button')));

    expect(service.localEvents, isEmpty);
    expect(find.text('Tulis masukan beta terlebih dahulu.'), findsOneWidget);
  });

  testWidgets('alat debug mengirim error non-fatal uji', (tester) async {
    final service = OfflineMonitoringService();

    await tester.pumpWidget(
      Week14App(monitoring: service, showDiagnostics: true),
    );

    await _scrollAndTap(
      tester,
      find.byKey(const Key('send_test_error_button')),
    );

    expect(service.localEvents, hasLength(1));
    expect(service.localEvents.first.name, 'non_fatal_error_reported');
    expect(service.localEvents.first.parameters, {
      'reason': 'beta_diagnostics',
      'error_type': 'StateError',
    });
  });
}
