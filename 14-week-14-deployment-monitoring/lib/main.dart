import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'monitoring/firebase_bootstrap.dart';
import 'monitoring/monitoring_service.dart';
import 'pages/beta_feedback_page.dart';

/// Versi/build kandidat beta, disamakan dengan `pubspec.yaml`.
const String appVersionLabel = '1.0.0+2';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final monitoring = await initializeMonitoring();
  runApp(Week14App(monitoring: monitoring));
}

class Week14App extends StatelessWidget {
  const Week14App({
    super.key,
    required this.monitoring,
    this.showDiagnostics = kDebugMode,
  });

  final MonitoringService monitoring;
  final bool showDiagnostics;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Week 14 Beta Monitor',
      navigatorObservers: monitoring.navigatorObservers,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: BetaFeedbackPage(
        monitoring: monitoring,
        showDiagnostics: showDiagnostics,
      ),
    );
  }
}
