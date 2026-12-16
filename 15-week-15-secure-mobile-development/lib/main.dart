import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'config/app_config.dart';
import 'data/auth_repository.dart';
import 'data/pinned_dio.dart';
import 'data/session_controller.dart';
import 'security/secure_token_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.validate();

  final controller = await _buildSessionController();
  runApp(SecureCampusApp(controller: controller));
}

Future<SessionController> _buildSessionController() async {
  if (AppConfig.useDemoBackend) {
    return SessionController(
      tokenStore: SecureTokenStore(),
      authRepository: DemoAuthRepository(),
    );
  }

  final pinnedCaBytes = (await rootBundle.load(AppConfig.pinnedCaAsset)).buffer
      .asUint8List();
  final dio = buildPinnedDio(pinnedCaBytes);
  return SessionController(
    tokenStore: SecureTokenStore(),
    authRepository: HttpAuthRepository(dio),
  );
}
