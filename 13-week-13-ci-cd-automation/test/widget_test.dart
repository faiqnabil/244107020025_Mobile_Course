import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:week_13_ci_cd_automation/main.dart';

void main() {
  testWidgets('menampilkan versi dan daftar pemeriksaan CI', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Release Checklist'), findsOneWidget);
    expect(find.text('Versi $appVersion'), findsOneWidget);
    expect(find.text('0 dari 4 pemeriksaan selesai'), findsOneWidget);
    expect(find.text('Format kode'), findsOneWidget);
    expect(find.text('Analisis statis'), findsOneWidget);
    expect(find.text('Pengujian'), findsOneWidget);
    expect(find.text('Build artefak'), findsOneWidget);
  });

  testWidgets('mencoret semua checklist menandai status siap rilis', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    for (final key in [
      'check-format',
      'check-analyze',
      'check-test',
      'check-build',
    ]) {
      await tester.tap(find.byKey(Key(key)));
      await tester.pump();
    }

    expect(find.text('4 dari 4 pemeriksaan selesai'), findsOneWidget);
    expect(
      find.text('Siap rilis: seluruh pemeriksaan otomatis lulus.'),
      findsOneWidget,
    );
    final status = tester.widget<Text>(find.byKey(const Key('release-status')));
    expect(status.data, contains('Siap rilis'));
  });
}
