import 'package:flutter/foundation.dart';

/// Tahapan pemeriksaan yang dijalankan pipeline CI/CD Minggu 13.
enum ChecklistStage { format, analyze, test, build }

/// Satu item pada daftar kesiapan rilis.
class ChecklistItem {
  const ChecklistItem({
    required this.stage,
    required this.label,
    required this.description,
  });

  final ChecklistStage stage;
  final String label;
  final String description;
}

/// Model daftar kesiapan rilis yang dapat diuji tanpa widget.
class ReleaseChecklist extends ChangeNotifier {
  ReleaseChecklist() {
    for (final item in items) {
      _completed[item.stage] = false;
    }
  }

  static const List<ChecklistItem> items = [
    ChecklistItem(
      stage: ChecklistStage.format,
      label: 'Format kode',
      description: 'dart format --output=none --set-exit-if-changed .',
    ),
    ChecklistItem(
      stage: ChecklistStage.analyze,
      label: 'Analisis statis',
      description: 'flutter analyze --fatal-infos',
    ),
    ChecklistItem(
      stage: ChecklistStage.test,
      label: 'Pengujian',
      description: 'flutter test --coverage',
    ),
    ChecklistItem(
      stage: ChecklistStage.build,
      label: 'Build artefak',
      description: 'flutter build apk --release & appbundle --release',
    ),
  ];

  final Map<ChecklistStage, bool> _completed = {};

  bool isDone(ChecklistStage stage) => _completed[stage] ?? false;

  int get completedCount =>
      ChecklistStage.values.where((stage) => isDone(stage)).length;

  int get totalCount => ChecklistStage.values.length;

  double get progress => completedCount / totalCount;

  bool get isReadyToRelease => completedCount == totalCount;

  void toggle(ChecklistStage stage) {
    _completed[stage] = !isDone(stage);
    notifyListeners();
  }
}
