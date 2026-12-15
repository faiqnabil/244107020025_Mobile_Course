import 'package:flutter_test/flutter_test.dart';
import 'package:week_14_deployment_monitoring/main.dart';
import 'package:week_14_deployment_monitoring/monitoring/monitoring_service.dart';

void main() {
  group('FirebaseMonitoringService', () {
    late String? loggedName;
    late Map<String, Object?>? loggedParameters;
    late Object? recordedError;
    late String? recordedReason;
    late bool? recordedFatal;
    late FirebaseMonitoringService service;

    setUp(() {
      loggedName = null;
      loggedParameters = null;
      recordedError = null;
      recordedReason = null;
      recordedFatal = null;
      service = FirebaseMonitoringService(
        navigatorObservers: const [],
        logEvent: (name, parameters) async {
          loggedName = name;
          loggedParameters = parameters;
        },
        recordError: (error, stack, {required reason, required fatal}) async {
          recordedError = error;
          recordedReason = reason;
          recordedFatal = fatal;
        },
      );
    });

    test(
      'mengirim event beta_feedback_sent dengan parameter non-sensitif',
      () async {
        await service.logBetaFeedbackSent(screenName: 'home');

        expect(loggedName, 'beta_feedback_sent');
        expect(loggedParameters, {'screen_name': 'home'});
        expect(service.isFirebaseEnabled, isTrue);
        expect(service.navigatorObservers, isEmpty);
        expect(service.localEvents, hasLength(1));
        expect(service.localEvents.first.name, 'beta_feedback_sent');
        expect(service.localEvents.first.parameters, {'screen_name': 'home'});
      },
    );

    test('menolak screenName kosong tanpa mengirim event', () async {
      await expectLater(
        () => service.logBetaFeedbackSent(screenName: '   '),
        throwsArgumentError,
      );
      expect(loggedName, isNull);
      expect(service.localEvents, isEmpty);
    });

    test('mengirim error non-fatal dengan fatal false', () async {
      final error = StateError('secret@example.com token=abc');

      await service.recordNonFatalError(
        error,
        StackTrace.current,
        reason: 'beta_diagnostics',
      );

      expect(recordedError, same(error));
      expect(recordedReason, 'beta_diagnostics');
      expect(recordedFatal, isFalse);
      expect(service.localEvents.first.name, 'non_fatal_error_reported');
      expect(service.localEvents.first.parameters, {
        'reason': 'beta_diagnostics',
        'error_type': 'StateError',
      });
      expect(
        service.localEvents.first.parameters.toString(),
        isNot(contains('secret@example.com')),
      );
      expect(
        service.localEvents.first.parameters.toString(),
        isNot(contains('token=abc')),
      );
    });

    test('membatasi cermin event lokal menjadi 20 event terbaru', () async {
      for (var i = 0; i < MonitoringService.maxLocalEvents + 5; i++) {
        await service.logBetaFeedbackSent(screenName: 'home');
      }

      expect(service.localEvents, hasLength(MonitoringService.maxLocalEvents));
    });
  });

  group('OfflineMonitoringService', () {
    test('mencatat event lokal tanpa mengklaim Firebase aktif', () async {
      final service = OfflineMonitoringService(
        unavailableReason: 'config_missing',
      );

      expect(service.isFirebaseEnabled, isFalse);
      expect(service.unavailableReason, 'config_missing');
      expect(service.navigatorObservers, isEmpty);

      await service.logBetaFeedbackSent(screenName: 'home');
      expect(service.localEvents.first.name, 'beta_feedback_sent');
      expect(service.localEvents.first.parameters, {'screen_name': 'home'});
    });

    test('label versi aplikasi sesuai pubspec', () {
      expect(appVersionLabel, '1.0.0+2');
    });
  });
}
