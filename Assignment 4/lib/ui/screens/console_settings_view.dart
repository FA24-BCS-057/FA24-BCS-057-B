import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/academic_constants.dart';
import '../../core/theme/botanical_palette.dart';
import '../../state/registry_providers.dart';

/// Screen 10: ConsoleSettingsView
/// Provides local SQLite database metrics, Supabase cloud connection status
/// and runtime configuration dialog (rejecting private service_role keys),
/// automatic sync preferences, onboarding replay, and application info.
class ConsoleSettingsView extends ConsumerWidget {
  const ConsoleSettingsView({super.key});

  String _formatBytes(int bytes) {
    if (bytes <= 0) return 'In-memory / < 1 KB';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _showConfigureCloudDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final current = ref.read(registryControllerProvider).cloudConfig;
    final urlCtrl = TextEditingController(text: current.url);
    final keyCtrl = TextEditingController(text: current.anonKey);
    final formKey = GlobalKey<FormState>();
    String? securityError;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Configure Supabase Connection'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enter your public Supabase Project URL and Anon (publishable) Key. Never paste a private service_role key into a mobile client.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('field_supabase_url'),
                    controller: urlCtrl,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Supabase Project URL',
                      hintText: 'https://your-project-ref.supabase.co',
                      prefixIcon: Icon(Icons.link_rounded),
                    ),
                    validator: (value) {
                      final v = (value ?? '').trim();
                      final uri = Uri.tryParse(v);
                      if (v.isEmpty || uri == null || !uri.hasAuthority) {
                        return 'Enter a valid HTTPS Supabase URL.';
                      }
                      if (uri.scheme != 'https' && uri.scheme != 'http') {
                        return 'URL must start with https://';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('field_supabase_anon_key'),
                    controller: keyCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Supabase Public Anon Key',
                      hintText: 'eyJhbGciOi... or sb_publishable_...',
                      prefixIcon: Icon(Icons.vpn_key_outlined),
                    ),
                    validator: (value) {
                      final v = (value ?? '').trim();
                      if (v.isEmpty) return 'Anon key is required.';
                      if (v.length < 16) return 'Key appears too short.';
                      return null;
                    },
                  ),
                  if (securityError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      securityError!,
                      style: const TextStyle(
                        color: BotanicalPalette.syncFailed,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            if (current.isConfigured)
              TextButton(
                onPressed: () async {
                  await ref
                      .read(registryControllerProvider.notifier)
                      .clearCloudConfiguration();
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(false);
                  }
                },
                child: const Text(
                  'Disconnect',
                  style: TextStyle(color: BotanicalPalette.syncFailed),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('btn_save_cloud_config'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final rawKey = keyCtrl.text.trim();
                if (rawKey.toLowerCase().contains('service_role') ||
                    rawKey.startsWith('sb_secret_')) {
                  setState(() {
                    securityError =
                        'Security Error: service_role / secret keys are prohibited in Flutter apps. Use the public anon key.';
                  });
                  return;
                }
                final ok = await ref
                    .read(registryControllerProvider.notifier)
                    .saveCloudConfiguration(
                      url: urlCtrl.text.trim(),
                      anonKey: rawKey,
                    );
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(ok);
                }
              },
              child: const Text('Save & Test'),
            ),
          ],
        ),
      ),
    );

    urlCtrl.dispose();
    keyCtrl.dispose();

    if (saved != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? 'Supabase connection verified and active.'
                : 'Supabase settings updated.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registryControllerProvider);
    final controller = ref.read(registryControllerProvider.notifier);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Cloud Connection Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: state.cloudReachable
                            ? BotanicalPalette.syncSyncedBg
                            : BotanicalPalette.sagePanel,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        state.cloudReachable
                            ? Icons.cloud_done_outlined
                            : Icons.cloud_queue_rounded,
                        color: state.cloudReachable
                            ? BotanicalPalette.syncSynced
                            : BotanicalPalette.pinePrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Supabase Cloud Backend',
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            state.cloudConfig.isConfigured
                                ? (state.cloudReachable
                                    ? 'Connected & reachable'
                                    : 'Configured (offline or awaiting table)')
                                : 'Local SQLite only — cloud not configured',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _SettingInfoTile(
                  label: 'Endpoint Host',
                  value: state.cloudConfig.hostLabel,
                ),
                _SettingInfoTile(
                  label: 'Public Anon Key',
                  value: state.cloudConfig.maskedAnonKey,
                ),
                _SettingInfoTile(
                  label: 'Config Source',
                  value: state.cloudConfig.source,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('btn_open_supabase_config'),
                    onPressed: () => _showConfigureCloudDialog(context, ref),
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: Text(
                      state.cloudConfig.isConfigured
                          ? 'Update Supabase Connection'
                          : 'Configure Supabase Connection',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Synchronization Preferences Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Synchronization Preferences',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Automatic Background Sync'),
                  subtitle: const Text(
                    'Automatically upload pending records when internet reconnects',
                  ),
                  activeColor: BotanicalPalette.pinePrimary,
                  value: state.autoSyncEnabled,
                  onChanged: (value) {
                    controller.updateSyncPreferences(autoSyncEnabled: value);
                  },
                ),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Retry Polling Interval',
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            'Periodic background retry cadence for queued items',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    DropdownButton<int>(
                      value: state.syncIntervalSeconds,
                      items: AcademicConstants.syncIntervalSecondsOptions
                          .map(
                            (sec) => DropdownMenuItem(
                              value: sec,
                              child: Text('${sec}s'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          controller.updateSyncPreferences(
                            intervalSeconds: value,
                          );
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Local SQLite Database Information Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Local SQLite Engine',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                _SettingInfoTile(
                  label: 'Database File',
                  value: AcademicConstants.localDatabaseName,
                ),
                _SettingInfoTile(
                  label: 'Active Students',
                  value: '${state.metrics.activeStudents}',
                ),
                _SettingInfoTile(
                  label: 'Deleted Tombstones',
                  value: '${state.metrics.deletedTombstones}',
                ),
                _SettingInfoTile(
                  label: 'Audit Log Entries',
                  value: '${state.auditLogs.length}',
                ),
                _SettingInfoTile(
                  label: 'Storage Footprint',
                  value: _formatBytes(state.databaseSizeBytes),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Application Information & Actions Card
        Card(
          color: BotanicalPalette.sagePanel,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Application Information',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                const _SettingInfoTile(
                  label: 'Application',
                  value: AcademicConstants.appName,
                ),
                const _SettingInfoTile(
                  label: 'Edition',
                  value: AcademicConstants.appSubtitle,
                ),
                const _SettingInfoTile(
                  label: 'Submitted By',
                  value:
                      '${AcademicConstants.studentName} (${AcademicConstants.studentRoll})',
                ),
                const _SettingInfoTile(
                  label: 'Version',
                  value: AcademicConstants.appVersion,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => controller.replayOnboarding(),
                  icon: const Icon(Icons.slideshow_rounded, size: 18),
                  label: const Text('Replay Registrar Tour'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingInfoTile extends StatelessWidget {
  const _SettingInfoTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: BotanicalPalette.inkDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
