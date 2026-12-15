import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/widgets.dart';

/// Nama event Analytics yang hanya berisi metadata non-sensitif.
const String betaFeedbackEventName = 'beta_feedback_sent';

/// Parameter event Analytics yang diizinkan untuk event beta feedback.
const String betaFeedbackScreenParam = 'screen_name';

/// Logger event Analytics yang dapat diganti saat pengujian.
typedef AnalyticsEventLogger = Future<void> Function(
  String name,
  Map<String, Object?> parameters,
);

/// Pencatat error Crashlytics yang dapat diganti saat pengujian.
typedef CrashErrorRecorder = Future<void> Function(
  Object error,
  StackTrace stack, {
  required String reason,
  required bool fatal,
});

/// Satu event non-sensitif yang dicerminkan secara lokal untuk demo/pengujian.
class MonitoringEvent {
  const MonitoringEvent({required this.name, required this.parameters});

  final String name;
  final Map<String, Object?> parameters;
}

/// Kontrak monitoring aplikasi beta.
///
/// Implementasi Firebase mengirim event ke Analytics dan error ke Crashlytics,
/// sedangkan implementasi offline hanya mencatat cermin lokal agar aplikasi
/// tetap dapat didemonstrasikan tanpa konfigurasi Firebase.
abstract class MonitoringService extends ChangeNotifier {
  static const int maxLocalEvents = 20;

  final List<MonitoringEvent> _localEvents = [];

  /// Daftar event terbaru (maksimal [maxLocalEvents], terbaru di indeks 0).
  List<MonitoringEvent> get localEvents => List.unmodifiable(_localEvents);

  bool get isFirebaseEnabled;

  String get backendLabel;

  String? get unavailableReason => null;

  List<NavigatorObserver> get navigatorObservers => const [];

  /// Mengirim event `beta_feedback_sent` hanya dengan parameter `screen_name`.
  ///
  /// Isi formulir masukan tidak pernah dimasukkan ke parameter event.
  Future<void> logBetaFeedbackSent({required String screenName}) async {
    final normalized = screenName.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        screenName,
        'screenName',
        'screenName tidak boleh kosong',
      );
    }
    await sendBetaFeedbackEvent(normalized);
    _addLocalEvent(betaFeedbackEventName, {
      betaFeedbackScreenParam: normalized,
    });
  }

  /// Mengirim satu error non-fatal buatan untuk memverifikasi Crashlytics.
  Future<void> recordNonFatalError(
    Object error,
    StackTrace stack, {
    required String reason,
  }) async {
    await sendNonFatalError(error, stack, reason);
    _addLocalEvent('non_fatal_error_reported', {
      'reason': reason,
      'error_type': error.runtimeType.toString(),
    });
  }

  @protected
  Future<void> sendBetaFeedbackEvent(String screenName);

  @protected
  Future<void> sendNonFatalError(Object error, StackTrace stack, String reason);

  void _addLocalEvent(String name, Map<String, Object?> parameters) {
    _localEvents.insert(
      0,
      MonitoringEvent(name: name, parameters: Map.unmodifiable(parameters)),
    );
    if (_localEvents.length > maxLocalEvents) {
      _localEvents.removeRange(maxLocalEvents, _localEvents.length);
    }
    notifyListeners();
  }
}

/// Implementasi Firebase: Analytics untuk event dan Crashlytics untuk error.
class FirebaseMonitoringService extends MonitoringService {
  FirebaseMonitoringService({
    AnalyticsEventLogger? logEvent,
    CrashErrorRecorder? recordError,
    List<NavigatorObserver>? navigatorObservers,
  }) : _logEvent = logEvent ?? _firebaseLogEvent,
       _recordError = recordError ?? _firebaseRecordError,
       _providedObservers = navigatorObservers;

  final AnalyticsEventLogger _logEvent;
  final CrashErrorRecorder _recordError;
  final List<NavigatorObserver>? _providedObservers;
  List<NavigatorObserver>? _cachedObservers;

  static Future<void> _firebaseLogEvent(
    String name,
    Map<String, Object?> parameters,
  ) => FirebaseAnalytics.instance.logEvent(name: name, parameters: parameters);

  static Future<void> _firebaseRecordError(
    Object error,
    StackTrace stack, {
    required String reason,
    required bool fatal,
  }) async {
    await FirebaseCrashlytics.instance.recordError(
      error,
      stack,
      reason: reason,
      fatal: fatal,
    );
  }

  @override
  bool get isFirebaseEnabled => true;

  @override
  String get backendLabel => 'Firebase Crashlytics + Analytics';

  @override
  List<NavigatorObserver> get navigatorObservers {
    final provided = _providedObservers;
    if (provided != null) {
      return provided;
    }
    return _cachedObservers ??= [
      FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance),
    ];
  }

  @override
  Future<void> sendBetaFeedbackEvent(String screenName) {
    return _logEvent(betaFeedbackEventName, {
      betaFeedbackScreenParam: screenName,
    });
  }

  @override
  Future<void> sendNonFatalError(
    Object error,
    StackTrace stack,
    String reason,
  ) {
    return _recordError(error, stack, reason: reason, fatal: false);
  }
}

/// Implementasi cadangan saat Firebase belum dikonfigurasi.
///
/// Tidak mengklaim data terkirim ke dashboard. Event hanya dicerminkan lokal
/// sebagai demonstrasi alternatif yang jujur.
class OfflineMonitoringService extends MonitoringService {
  OfflineMonitoringService({this.unavailableReason});

  @override
  final String? unavailableReason;

  @override
  bool get isFirebaseEnabled => false;

  @override
  String get backendLabel => 'Demo lokal (Firebase belum dikonfigurasi)';

  @override
  Future<void> sendBetaFeedbackEvent(String screenName) async {}

  @override
  Future<void> sendNonFatalError(
    Object error,
    StackTrace stack,
    String reason,
  ) async {}
}
