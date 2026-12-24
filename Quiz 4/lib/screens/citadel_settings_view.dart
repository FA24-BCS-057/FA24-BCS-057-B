import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/citadel_palette.dart';
import '../data/citadel_persistence.dart';
import '../widgets/citadel_ui_components.dart';

class CitadelSettingsView extends ConsumerWidget {
  const CitadelSettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(citadelProfileProvider);
    final notifier = ref.read(citadelProfileProvider.notifier);

    return Scaffold(
      backgroundColor: CitadelPalette.alabasterMarble,
      appBar: AppBar(title: const Text('SETTINGS & AUDIO')),
      body: MarbleBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const _SectionHeader(title: 'AUDIO & TACTILE FEEDBACK'),
            const SizedBox(height: 10),
            MarbleCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(
                      Icons.music_note_rounded,
                      color: CitadelPalette.royalTeal,
                    ),
                    title: Text(
                      'Ambient Citadel Music',
                      style: CitadelPalette.bodyFont(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'Native Android looping harp & chime soundtrack',
                      style: CitadelPalette.bodyFont(
                        fontSize: 12,
                        color: CitadelPalette.slateMuted,
                      ),
                    ),
                    value: profile.musicEnabled,
                    onChanged: notifier.toggleMusic,
                  ),
                  const Divider(height: 1, color: CitadelPalette.mistDivider),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(
                      Icons.volume_up_rounded,
                      color: CitadelPalette.topazGold,
                    ),
                    title: Text(
                      'Sound Effects (SFX)',
                      style: CitadelPalette.bodyFont(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'Sphere launches, ricochets, crystal shatters & beams',
                      style: CitadelPalette.bodyFont(
                        fontSize: 12,
                        color: CitadelPalette.slateMuted,
                      ),
                    ),
                    value: profile.sfxEnabled,
                    onChanged: notifier.toggleSfx,
                  ),
                  const Divider(height: 1, color: CitadelPalette.mistDivider),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(
                      Icons.vibration_rounded,
                      color: CitadelPalette.royalAmethyst,
                    ),
                    title: Text(
                      'Haptic Feedback',
                      style: CitadelPalette.bodyFont(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'Subtle tactile vibration on breaks & relic bursts',
                      style: CitadelPalette.bodyFont(
                        fontSize: 12,
                        color: CitadelPalette.slateMuted,
                      ),
                    ),
                    value: profile.hapticsEnabled,
                    onChanged: notifier.toggleHaptics,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const _SectionHeader(title: 'GAMEPLAY PRECISION'),
            const SizedBox(height: 10),
            MarbleCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(
                  Icons.architecture_rounded,
                  color: CitadelPalette.botanicalJade,
                ),
                title: Text(
                  'Wall-Ricochet Aim Reflection',
                  style: CitadelPalette.bodyFont(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Show dotted brass bounce preview off arena side walls',
                  style: CitadelPalette.bodyFont(
                    fontSize: 12,
                    color: CitadelPalette.slateMuted,
                  ),
                ),
                value: profile.aimReflectionEnabled,
                onChanged: notifier.toggleAimReflection,
              ),
            ),
            const SizedBox(height: 22),
            const _SectionHeader(title: 'PROFILE STORAGE'),
            const SizedBox(height: 10),
            MarbleCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.storage_rounded,
                        color: CitadelPalette.sapphireSlate,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Local Save Profile',
                              style: CitadelPalette.bodyFont(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'High Score: ${profile.highScore} • ${profile.totalStars} Stars • ${profile.careerBricksShattered} Tiles Shattered',
                              style: CitadelPalette.bodyFont(
                                fontSize: 12,
                                color: CitadelPalette.slateMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => _confirmReset(context, notifier),
                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    label: const Text('Reset Saved Progress'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CitadelPalette.coralRuby,
                      side: BorderSide(
                        color: CitadelPalette.coralRuby.withOpacity(0.5),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                'PrismCitadel 3D 057 • Quiz 4 • Samiya (FA24-BCS-057)',
                style: CitadelPalette.bodyFont(
                  fontSize: 11.5,
                  color: CitadelPalette.slateMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(
    BuildContext context,
    CitadelProfileNotifier notifier,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: CitadelPalette.crispIvory,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Reset Citadel Progress?',
          style: CitadelPalette.displayFont(fontSize: 18),
        ),
        content: Text(
          'This will clear your unlocked chapters, star ratings, high scores, and earned trophies.',
          style: CitadelPalette.bodyFont(
            fontSize: 13.5,
            color: CitadelPalette.slateMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: CitadelPalette.coralRuby,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await notifier.resetAllProgress();
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: CitadelPalette.bodyFont(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: CitadelPalette.brassTrim,
        letterSpacing: 1.4,
      ),
    );
  }
}
