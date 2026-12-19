import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../index/photo_index_store.dart';

import '../state/settings_providers.dart';

/// Settings for the "Working-Set Pool" described in `docs/PLAN.md`
/// ("Arbeitsmenge (Working-Set-Pool) & Auffüll-Job").
class PoolSettingsScreen extends ConsumerWidget {
  const PoolSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pool/Index')),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Fehler: $e')),
        data: (settings) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Die Diashow zeigt jeden Tag eine zufällige Auswahl aus dem '
              'gesamten Index.',
            ),
            const SizedBox(height: 16),
            Text('Zufallsauswahl pro Tag: ${settings.selectionCount} Bilder',
                style: Theme.of(context).textTheme.titleMedium),
            Slider(
              value: settings.selectionCount.toDouble(),
              min: 100,
              max: 5000,
              divisions: 49,
              label: '${settings.selectionCount}',
              onChanged: (v) => notifier
                  .updateSettings((s) => s.copyWith(selectionCount: v.round())),
            ),
            const SizedBox(height: 16),
            Text('Index-Aktualisierung: alle ${settings.indexRefreshHours} h',
                style: Theme.of(context).textTheme.titleMedium),
            Slider(
              value: settings.indexRefreshHours.toDouble(),
              min: 6,
              max: 168,
              divisions: 27,
              label: '${settings.indexRefreshHours} h',
              onChanged: (v) => notifier.updateSettings(
                  (s) => s.copyWith(indexRefreshHours: v.round())),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(photoIndexStoreProvider).clear();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text(
                        'Index wird beim nächsten Laden der Diashow neu aufgebaut'),
                  ));
                }
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Index jetzt neu aufbauen'),
            ),
            const Divider(height: 32),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.nasWindowTitle),
              subtitle: Text(settings.preparationEnabled
                  ? l10n.nasWindowSubtitle
                  : l10n.nasWindowNeedsPreparation),
              value: settings.nasWindowEnabled && settings.preparationEnabled,
              onChanged: !settings.preparationEnabled
                  ? null
                  : (v) => notifier
                      .updateSettings((s) => s.copyWith(nasWindowEnabled: v)),
            ),
            if (settings.nasWindowEnabled && settings.preparationEnabled) ...[
              _TimeTile(
                title: l10n.nasWindowFrom,
                minutes: settings.nasWindowStartMinutes,
                onPicked: (m) => notifier.updateSettings(
                    (s) => s.copyWith(nasWindowStartMinutes: m)),
              ),
              _TimeTile(
                title: l10n.nasWindowTo,
                minutes: settings.nasWindowEndMinutes,
                onPicked: (m) => notifier
                    .updateSettings((s) => s.copyWith(nasWindowEndMinutes: m)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A row that shows a time of day and opens the time picker.
class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.title,
    required this.minutes,
    required this.onPicked,
  });

  final String title;

  /// Minutes since midnight.
  final int minutes;
  final ValueChanged<int> onPicked;

  @override
  Widget build(BuildContext context) {
    final time = TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      trailing: Text(time.format(context)),
      onTap: () async {
        final picked =
            await showTimePicker(context: context, initialTime: time);
        if (picked != null) onPicked(picked.hour * 60 + picked.minute);
      },
    );
  }
}
