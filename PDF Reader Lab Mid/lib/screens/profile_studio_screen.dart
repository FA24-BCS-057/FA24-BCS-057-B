import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/atelier_palette.dart';
import '../providers/atelier_controllers.dart';
import '../services/atelier_export_dispatcher.dart';
import '../utils/atelier_formatters.dart';
import '../widgets/atelier_modals_057.dart';

class ProfileStudioScreen057 extends StatelessWidget {
  const ProfileStudioScreen057({super.key});

  Future<bool> _askConfirm(
    BuildContext context, {
    required String heading,
    required String detail,
    required String buttonText,
  }) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(heading),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AtelierPalette057.coralDanger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(buttonText),
          ),
        ],
      ),
    );
    return yes == true;
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<AtelierCatalogController>();
    final prefsCtrl = context.watch<AtelierPrefsController>();
    final prefs = prefsCtrl.prefs;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile Hero Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AtelierPalette057.pureWhiteCard,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AtelierPalette057.mintBorder),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AtelierPalette057.lightMintAccent,
                  child: const Text(
                    'S',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AtelierPalette057.emeraldPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        AtelierPalette057.studentAuthor,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${catalog.manuscripts.length} Manuscripts • ${catalog.pins.length} Pins • ${AtelierFormatters057.readableSize(catalog.totalVaultBytes)}',
                        style: const TextStyle(
                          color: AtelierPalette057.mutedSlateText,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 1. Editorial Theme & Reading Defaults
          _sectionBox(
            heading: 'Editorial Theme & Reading Defaults',
            icon: Icons.tune_rounded,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Evening Dark UI Mode'),
                subtitle: const Text(
                  'Switch from Soft White Editorial UI to Evening Slate',
                ),
                value: prefs.useEveningTheme,
                activeColor: AtelierPalette057.emeraldPrimary,
                onChanged: (v) =>
                    prefsCtrl.applyPrefs(prefs.copyWith(useEveningTheme: v)),
              ),
              DropdownButtonFormField<String>(
                value: prefs.preferredLocale,
                decoration: const InputDecoration(
                  labelText: 'Greeting & UI Language',
                  prefixIcon: Icon(Icons.language_rounded),
                ),
                items: const [
                  DropdownMenuItem(value: 'English', child: Text('English')),
                  DropdownMenuItem(
                    value: 'Urdu (Roman)',
                    child: Text('Urdu (Roman)'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) {
                    prefsCtrl.applyPrefs(prefs.copyWith(preferredLocale: v));
                  }
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: prefs.paperCanvasMode,
                decoration: const InputDecoration(
                  labelText: 'Default PDF Canvas Style',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'clean',
                    child: Text('Crisp Daylight White'),
                  ),
                  DropdownMenuItem(
                    value: 'cream',
                    child: Text('Editorial Warm Cream'),
                  ),
                  DropdownMenuItem(
                    value: 'mint',
                    child: Text('Soft Mint Tint'),
                  ),
                  DropdownMenuItem(
                    value: 'night',
                    child: Text('Evening Charcoal'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) {
                    prefsCtrl.applyPrefs(prefs.copyWith(paperCanvasMode: v));
                  }
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Default Reader Zoom',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    '${(prefs.initialZoomFactor * 100).round()}%',
                    style: const TextStyle(
                      color: AtelierPalette057.emeraldPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              Slider(
                value: prefs.initialZoomFactor.clamp(0.75, 2.0),
                min: 0.75,
                max: 2.0,
                divisions: 5,
                activeColor: AtelierPalette057.emeraldPrimary,
                onChanged: (v) =>
                    prefsCtrl.applyPrefs(prefs.copyWith(initialZoomFactor: v)),
              ),
              DropdownButtonFormField<String>(
                value: prefs.orientationMode,
                decoration: const InputDecoration(
                  labelText: 'Orientation Preference',
                  prefixIcon: Icon(Icons.screen_rotation_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: 'auto', child: Text('Automatic')),
                  DropdownMenuItem(
                    value: 'portrait',
                    child: Text('Portrait Study'),
                  ),
                  DropdownMenuItem(
                    value: 'landscape',
                    child: Text('Landscape Spread'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) {
                    prefsCtrl.applyPrefs(prefs.copyWith(orientationMode: v));
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. Study Habits & Notification Chimes
          _sectionBox(
            heading: 'Reading Habit Reminders & Chime Sounds',
            icon: Icons.notifications_none_rounded,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Daily Study Goal Reminders'),
                subtitle: Text(
                  'Target: ${prefs.dailyReadingTargetMin} min/day (${prefs.loggedMinutesToday} min logged)',
                ),
                value: prefs.habitRemindersOn,
                activeColor: AtelierPalette057.emeraldPrimary,
                onChanged: (v) =>
                    prefsCtrl.applyPrefs(prefs.copyWith(habitRemindersOn: v)),
              ),
              Slider(
                value: prefs.dailyReadingTargetMin.clamp(15, 120).toDouble(),
                min: 15,
                max: 120,
                divisions: 7,
                activeColor: AtelierPalette057.tealSecondary,
                onChanged: (v) => prefsCtrl.applyPrefs(
                  prefs.copyWith(dailyReadingTargetMin: v.round()),
                ),
              ),
              DropdownButtonFormField<String>(
                value: AtelierPalette057.chimeTones.contains(prefs.chimeSound)
                    ? prefs.chimeSound
                    : AtelierPalette057.chimeTones.first,
                decoration: const InputDecoration(
                  labelText: 'Notification Chime Tone',
                  prefixIcon: Icon(Icons.audiotrack_outlined),
                ),
                items: AtelierPalette057.chimeTones
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    prefsCtrl.applyPrefs(prefs.copyWith(chimeSound: v));
                  }
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () async {
                    final doc = catalog.recentlyViewed.isNotEmpty
                        ? catalog.recentlyViewed.first.displayTitle
                        : null;
                    final alert =
                        await prefsCtrl.triggerHabitChime(suggestedDoc: doc);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${alert.headline} — ${alert.detail}'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Play Study Chime & Preview Reminder'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 3. Portfolio Exports (CSV, PDF Digest, Email)
          _sectionBox(
            heading: 'Portfolio Export Suite (CSV • PDF • Email)',
            icon: Icons.ios_share_rounded,
            children: [
              const Text(
                'Export your manuscript catalog, pinned bookmarks, and reading activity ledger.',
                style: TextStyle(
                  color: AtelierPalette057.mutedSlateText,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: () async {
                      final csv = AtelierExportDispatcher057.composeCsvLedger(
                        manuscripts: catalog.manuscripts,
                        pins: catalog.pins,
                        sessions: catalog.sessions,
                      );
                      await AtelierExportDispatcher057.shareCsvLedger(csv);
                    },
                    icon: const Icon(Icons.table_rows_rounded, size: 17),
                    label: const Text('Export CSV'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final pdfBytes = await AtelierExportDispatcher057
                          .composeExecutiveDigestPdf(
                        manuscripts: catalog.manuscripts,
                        pins: catalog.pins,
                        sessions: catalog.sessions,
                      );
                      final digest =
                          await catalog.repository.indexRawPdfBytes(
                        bytes: pdfBytes,
                        filename: 'Atelier_057_Portfolio_Digest.pdf',
                        customTitle: 'PDF Reader 057 Executive Digest',
                        categoryLabel: 'Business',
                      );
                      await catalog.reloadCatalog();
                      if (!context.mounted) return;
                      AtelierModals057.launchReader(context, digest);
                    },
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                    label: const Text('Build PDF Digest'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final sent =
                          await AtelierExportDispatcher057.composeEmailDigest(
                        manuscripts: catalog.manuscripts,
                        pins: catalog.pins,
                      );
                      if (!sent && context.mounted) {
                        final csv =
                            AtelierExportDispatcher057.composeCsvLedger(
                          manuscripts: catalog.manuscripts,
                          pins: catalog.pins,
                          sessions: catalog.sessions,
                        );
                        await AtelierExportDispatcher057.shareCsvLedger(csv);
                      }
                    },
                    icon: const Icon(Icons.mail_outline_rounded, size: 17),
                    label: const Text('Email Digest'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 4. Storage, Maintenance, Privacy & About
          _sectionBox(
            heading: 'Storage, Maintenance & About',
            icon: Icons.verified_user_outlined,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.cloud_off_rounded,
                  color: AtelierPalette057.emeraldPrimary,
                ),
                title: const Text('Offline Privacy First'),
                subtitle: const Text(
                  'All manuscripts, annotations, and study sessions are stored locally inside SQLite.',
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.cleaning_services_outlined),
                title: const Text('Clear Render Cache'),
                onTap: () {
                  PaintingBinding.instance.imageCache.clear();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Cleared rendered image cache.'),
                    ),
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.history_toggle_off_rounded,
                  color: AtelierPalette057.goldStar,
                ),
                title: const Text('Clear Reading Activity History'),
                onTap: () async {
                  final ok = await _askConfirm(
                    context,
                    heading: 'Clear Activity Ledger?',
                    detail:
                        'Clear recent reading session records while keeping all PDFs and bookmarks safe?',
                    buttonText: 'Clear Ledger',
                  );
                  if (ok) await catalog.clearHistoryLedger();
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.settings_backup_restore_rounded,
                  color: AtelierPalette057.coralDanger,
                ),
                title: const Text('Reset Studio Preferences'),
                onTap: () async {
                  final ok = await _askConfirm(
                    context,
                    heading: 'Reset Preferences?',
                    detail:
                        'Restore theme, default zoom, canvas style, and chime settings to defaults?',
                    buttonText: 'Reset',
                  );
                  if (ok) await prefsCtrl.restoreFactoryDefaults();
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.rate_review_outlined),
                title: const Text('Share Feedback'),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Thank you for reviewing PDF Reader 057!',
                      ),
                    ),
                  );
                },
              ),
              const Divider(height: 18),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.workspace_premium_rounded,
                  color: AtelierPalette057.emeraldPrimary,
                ),
                title: const Text(AtelierPalette057.appTitle),
                subtitle: const Text(
                  '${AtelierPalette057.versionLabel} • ${AtelierPalette057.studentAuthor}\n${AtelierPalette057.academicBanner}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionBox({
    required String heading,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AtelierPalette057.pureWhiteCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AtelierPalette057.slateBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AtelierPalette057.emeraldPrimary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  heading,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}
