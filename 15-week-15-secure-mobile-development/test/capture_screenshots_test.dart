import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:secure_campus_notes/app.dart';
import 'package:secure_campus_notes/data/session_controller.dart';
import 'package:secure_campus_notes/security/safe_logger.dart';

import 'support/fakes.dart';

Future<void> _loadRealFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null) {
    return;
  }
  final fontsDir = Directory('$flutterRoot/bin/cache/artifacts/material_fonts');
  if (!fontsDir.existsSync()) {
    return;
  }

  Future<void> loadFamily(String family, List<String> fileNames) async {
    final loader = FontLoader(family);
    var found = false;
    for (final name in fileNames) {
      final file = File('${fontsDir.path}/$name');
      if (file.existsSync()) {
        found = true;
        final bytes = await file.readAsBytes();
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      }
    }
    if (found) {
      await loader.load();
    }
  }

  await loadFamily('Roboto', <String>[
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]);
  await loadFamily('MaterialIcons', <String>['materialicons-regular.otf']);
}

Future<void> _capturePng(
  WidgetTester tester,
  GlobalKey key,
  String filename,
) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('screenshots/$filename').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadRealFonts();
  });

  testWidgets('capture login page', (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = SessionController(
      tokenStore: FakeTokenStore(),
      authRepository: FakeAuthRepository(),
      logger: SafeLogger(enabled: false),
    );
    final key = GlobalKey();

    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: SecureCampusApp(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    await _capturePng(tester, key, '01-login.png');
  });

  testWidgets('capture dashboard after token refresh', (tester) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final controller = SessionController(
      tokenStore: FakeTokenStore(
        access: 'demo_access.1.0123456789abcdef01234567',
        refresh: 'demo_refresh.2.fedcba9876543210fedcba98',
      ),
      authRepository: FakeAuthRepository(),
      logger: SafeLogger(enabled: false),
    );
    final key = GlobalKey();

    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: SecureCampusApp(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('refreshButton')));
    await tester.pumpAndSettle();
    await _capturePng(tester, key, '02-dashboard.png');
  });
}
