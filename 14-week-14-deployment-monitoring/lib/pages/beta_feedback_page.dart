import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../monitoring/monitoring_service.dart';
import '../services/log_sanitizer.dart';

/// Layar utama kandidat beta: formulir masukan lokal + panel monitoring.
class BetaFeedbackPage extends StatefulWidget {
  const BetaFeedbackPage({
    super.key,
    required this.monitoring,
    this.showDiagnostics = kDebugMode,
  });

  final MonitoringService monitoring;
  final bool showDiagnostics;

  @override
  State<BetaFeedbackPage> createState() => _BetaFeedbackPageState();
}

class _BetaFeedbackPageState extends State<BetaFeedbackPage> {
  final TextEditingController _feedbackController = TextEditingController();
  bool _sendingFeedback = false;
  bool _sendingDiagnostic = false;

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    final feedback = _feedbackController.text.trim();
    if (feedback.isEmpty) {
      _showMessage('Tulis masukan beta terlebih dahulu.');
      return;
    }
    if (LogSanitizer.containsPii(feedback)) {
      _showMessage(
        'Masukan ditolak: jangan masukkan email, nomor HP, NIK, atau token.',
      );
      return;
    }

    setState(() => _sendingFeedback = true);
    try {
      // Hanya nama layar yang dikirim; isi masukan tidak masuk ke Analytics.
      await widget.monitoring.logBetaFeedbackSent(screenName: 'home');
      if (!mounted) {
        return;
      }
      _feedbackController.clear();
      _showMessage(
        'Masukan diterima secara lokal. Event non-sensitif '
        'beta_feedback_sent (screen_name=home) dicatat.',
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage('Gagal mencatat event monitoring. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _sendingFeedback = false);
      }
    }
  }

  Future<void> _sendNonFatalTestError() async {
    setState(() => _sendingDiagnostic = true);
    try {
      await widget.monitoring.recordNonFatalError(
        StateError('Simulated non-fatal beta error'),
        StackTrace.current,
        reason: 'beta_diagnostics',
      );
      if (!mounted) {
        return;
      }
      _showMessage(
        'Error non-fatal uji dicatat pada backend aktif atau cermin lokal.',
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showMessage('Gagal mengirim error non-fatal uji.');
    } finally {
      if (mounted) {
        setState(() => _sendingDiagnostic = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final monitoring = widget.monitoring;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.inversePrimary,
        title: const Text('Week 14 Beta Monitor'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StatusCard(monitoring: monitoring),
            const SizedBox(height: 12),
            const _ReleaseInfoCard(),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Masukan beta',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Isi masukan tidak dikirim ke Analytics/Crashlytics dan '
                      'tidak disimpan di server. Hanya metadata layar yang '
                      'dicatat melalui event beta_feedback_sent.',
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('feedback_field'),
                      controller: _feedbackController,
                      maxLength: 200,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Tulis masukan untuk tim beta',
                        hintText: 'Jangan isi data pribadi atau kredensial.',
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      key: const Key('send_feedback_button'),
                      onPressed: _sendingFeedback ? null : _submitFeedback,
                      icon: const Icon(Icons.send),
                      label: const Text('Kirim masukan beta'),
                    ),
                  ],
                ),
              ),
            ),
            if (widget.showDiagnostics) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Alat uji monitoring (debug)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Hanya untuk build/perangkat uji. Mengirim error '
                        'non-fatal buatan untuk verifikasi Crashlytics; '
                        'tidak memicu crash fatal.',
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const Key('send_test_error_button'),
                        onPressed: _sendingDiagnostic
                            ? null
                            : _sendNonFatalTestError,
                        icon: const Icon(Icons.bug_report_outlined),
                        label: const Text('Kirim error non-fatal uji'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            _LocalEventCard(monitoring: monitoring),
            const SizedBox(height: 12),
            Text(
              'Catatan: panel event di atas adalah cermin lokal untuk demo dan '
              'pengujian otomatis. Verifikasi dashboard Firebase hanya dapat '
              'dilakukan setelah project Firebase dan perangkat uji tersedia.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.monitoring});

  final MonitoringService monitoring;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final active = monitoring.isFirebaseEnabled;
    return Card(
      color: active ? colors.primaryContainer : colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(active ? Icons.cloud_done_outlined : Icons.cloud_off_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    monitoring.backendLabel,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    active
                        ? 'Crashlytics dan Analytics siap menerima data '
                              'non-sensitif.'
                        : 'Firebase tidak dapat diinisialisasi pada lingkungan '
                              'ini. Event hanya dicatat di memori lokal dan '
                              'tidak diklaim masuk ke dashboard.',
                  ),
                  if (monitoring.unavailableReason != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Alasan teknis: ${monitoring.unavailableReason}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReleaseInfoCard extends StatelessWidget {
  const _ReleaseInfoCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kandidat rilis beta',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            Text('Versi aplikasi: 1.0.0 (build 2)'),
            Text('Kanal: Internal testing / distribusi privat'),
            Text('Layar monitoring: home'),
          ],
        ),
      ),
    );
  }
}

class _LocalEventCard extends StatelessWidget {
  const _LocalEventCard({required this.monitoring});

  final MonitoringService monitoring;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ListenableBuilder(
          listenable: monitoring,
          builder: (context, _) {
            final events = monitoring.localEvents;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cermin event lokal (non-sensitif)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Maksimal ${MonitoringService.maxLocalEvents} event terakhir, '
                  'tanpa isi formulir, email, token, atau ID pengguna.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (events.isEmpty)
                  const Text('Belum ada event tercatat.')
                else
                  for (final event in events)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${event.name} ${_formatParameters(event.parameters)}',
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }

  static String _formatParameters(Map<String, Object?> parameters) {
    if (parameters.isEmpty) {
      return '{}';
    }
    final entries = parameters.entries
        .map((entry) => '${entry.key}=${entry.value}')
        .join(', ');
    return '{$entries}';
  }
}
