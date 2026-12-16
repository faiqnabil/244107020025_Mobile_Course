import 'package:material_ui/material_ui.dart';

import '../data/session_controller.dart';
import '../security/log_sanitizer.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.controller});

  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sampleLog = LogSanitizer.sanitize(
      'Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJ1c2VyIn0.sig '
      'email: mahasiswa@example.ac.id password: rahasia123',
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Secure Campus Notes'),
        actions: [
          IconButton(
            key: const Key('logoutIconButton'),
            tooltip: 'Keluar',
            onPressed: controller.isBusy ? null : controller.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.verified_user,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Sesi aktif',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Access token: ${controller.accessTokenPreview}'),
                  const SizedBox(height: 4),
                  Text('Refresh berhasil: ${controller.refreshCount}x'),
                  if (controller.message != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      controller.message!,
                      key: const Key('homeMessage'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        key: const Key('refreshButton'),
                        onPressed: controller.isBusy
                            ? null
                            : controller.refreshSession,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Simulasikan 401 dan refresh'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('logoutButton'),
                        onPressed: controller.isBusy ? null : controller.logout,
                        icon: const Icon(Icons.logout),
                        label: const Text('Keluar & hapus token'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kontrol keamanan aktif',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const _ChecklistItem(
                    icon: Icons.key,
                    title: 'Secure storage',
                    subtitle:
                        'Token disimpan di Keystore/Keychain via '
                        'flutter_secure_storage, bukan SharedPreferences.',
                  ),
                  const _ChecklistItem(
                    icon: Icons.lock,
                    title: 'TLS + certificate pinning',
                    subtitle: 'Dio memakai CA yang dipin dan menolak sertifikat lain.',
                  ),
                  const _ChecklistItem(
                    icon: Icons.text_snippet_outlined,
                    title: 'Redaksi log',
                    subtitle:
                        'Token, password, email, NIK, dan nomor HP disamarkan.',
                  ),
                  const _ChecklistItem(
                    icon: Icons.phone_android,
                    title: 'Hardening Android',
                    subtitle:
                        'allowBackup=false, cleartext=false, FLAG_SECURE, '
                        'network security config.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Contoh log tersanitasi',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    sampleLog,
                    key: const Key('sanitizedLogSample'),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChecklistItem extends StatelessWidget {
  const _ChecklistItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
