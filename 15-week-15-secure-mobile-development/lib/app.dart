import 'package:material_ui/material_ui.dart';

import 'data/session_controller.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';

class SecureCampusApp extends StatefulWidget {
  const SecureCampusApp({super.key, required this.controller});

  final SessionController controller;

  @override
  State<SecureCampusApp> createState() => _SecureCampusAppState();
}

class _SecureCampusAppState extends State<SecureCampusApp> {
  @override
  void initState() {
    super.initState();
    widget.controller.restoreSession();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Secure Campus Notes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F5C4D)),
        useMaterial3: true,
      ),
      home: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          if (widget.controller.isAuthenticated) {
            return HomePage(controller: widget.controller);
          }
          return LoginPage(controller: widget.controller);
        },
      ),
    );
  }
}
