import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'monitoring_service.dart';

/// Menginisialisasi Firebase dan pemasangan handler Crashlytics.
///
/// Jika konfigurasi platform (`google-services.json` / `GoogleService-Info.plist`)
/// belum tersedia, aplikasi tetap berjalan dengan [OfflineMonitoringService]
/// agar mode demo lokal dapat diuji tanpa mengklaim data masuk ke dashboard.
Future<MonitoringService> initializeMonitoring() async {
  try {
    await Firebase.initializeApp();

    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true),
      );
      return true;
    };

    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
    return FirebaseMonitoringService();
  } catch (error) {
    debugPrint(
      'Firebase tidak tersedia; memakai mode monitoring lokal '
      '(${error.runtimeType}).',
    );
    return OfflineMonitoringService(
      unavailableReason: error.runtimeType.toString(),
    );
  }
}
