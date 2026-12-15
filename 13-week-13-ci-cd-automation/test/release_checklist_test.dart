import 'package:flutter_test/flutter_test.dart';
import 'package:week_13_ci_cd_automation/release_checklist.dart';

void main() {
  group('ReleaseChecklist', () {
    test('mulai dari nol dan belum siap rilis', () {
      final checklist = ReleaseChecklist();

      expect(checklist.completedCount, 0);
      expect(checklist.totalCount, 4);
      expect(checklist.progress, 0);
      expect(checklist.isReadyToRelease, isFalse);
    });

    test('toggle memperbarui progres dan status siap rilis', () {
      final checklist = ReleaseChecklist();

      checklist.toggle(ChecklistStage.format);
      expect(checklist.isDone(ChecklistStage.format), isTrue);
      expect(checklist.completedCount, 1);
      expect(checklist.progress, 0.25);
      expect(checklist.isReadyToRelease, isFalse);

      checklist.toggle(ChecklistStage.analyze);
      checklist.toggle(ChecklistStage.test);
      checklist.toggle(ChecklistStage.build);
      expect(checklist.completedCount, 4);
      expect(checklist.progress, 1);
      expect(checklist.isReadyToRelease, isTrue);

      checklist.toggle(ChecklistStage.build);
      expect(checklist.isReadyToRelease, isFalse);
    });
  });
}
