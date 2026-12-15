import 'package:material_ui/material_ui.dart';

import 'release_checklist.dart';

const String appVersion = '1.1.0+2';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Release Checklist',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
        useMaterial3: true,
      ),
      home: const ReleaseChecklistPage(),
    );
  }
}

class ReleaseChecklistPage extends StatefulWidget {
  const ReleaseChecklistPage({super.key});

  @override
  State<ReleaseChecklistPage> createState() => _ReleaseChecklistPageState();
}

class _ReleaseChecklistPageState extends State<ReleaseChecklistPage> {
  final ReleaseChecklist _checklist = ReleaseChecklist();

  @override
  void dispose() {
    _checklist.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _checklist,
      builder: (context, _) {
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Release Checklist'),
            backgroundColor: theme.colorScheme.primaryContainer,
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: _checklist.isReadyToRelease
                    ? theme.colorScheme.primaryContainer
                    : theme.colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Versi $appVersion',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_checklist.completedCount} dari '
                        '${_checklist.totalCount} pemeriksaan selesai',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(value: _checklist.progress),
                      const SizedBox(height: 12),
                      Text(
                        _checklist.isReadyToRelease
                            ? 'Siap rilis: seluruh pemeriksaan otomatis lulus.'
                            : 'Lengkapi seluruh pemeriksaan sebelum rilis.',
                        key: const Key('release-status'),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              for (final item in ReleaseChecklist.items)
                CheckboxListTile(
                  key: Key('check-${item.stage.name}'),
                  value: _checklist.isDone(item.stage),
                  onChanged: (_) => _checklist.toggle(item.stage),
                  title: Text(item.label),
                  subtitle: Text(item.description),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
            ],
          ),
        );
      },
    );
  }
}
