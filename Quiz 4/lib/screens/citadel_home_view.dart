import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/citadel_audio_engine.dart';
import '../core/citadel_palette.dart';
import '../data/citadel_persistence.dart';
import '../data/citadel_stages.dart';
import '../widgets/citadel_ui_components.dart';
import 'citadel_arena_view.dart';
import 'citadel_guide_view.dart';
import 'citadel_levels_view.dart';
import 'citadel_settings_view.dart';
import 'citadel_trophies_view.dart';

class CitadelHomeView extends ConsumerWidget {
  const CitadelHomeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(citadelProfileProvider);
    const maxStars = CitadelStages.totalCampaignStages * 3;
    final currentChapter = CitadelStages.byNumber(profile.unlockedStage);

    return Scaffold(
      backgroundColor: CitadelPalette.alabasterMarble,
      body: MarbleBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Bar: Edition badge & Quick Audio/Settings
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: CitadelPalette.crispIvory,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: CitadelPalette.travertineBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.diamond_rounded,
                            size: 14,
                            color: CitadelPalette.brassTrim,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'FA24-BCS-057  •  3D EDITION',
                            style: CitadelPalette.bodyFont(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: CitadelPalette.royalTeal,
                              letterSpacing: 0.9,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    _HeaderIconPill(
                      icon: profile.sfxEnabled
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      tooltip: 'Toggle Sound',
                      onTap: () {
                        ref
                            .read(citadelProfileProvider.notifier)
                            .toggleSfx(!profile.sfxEnabled);
                      },
                    ),
                    const SizedBox(width: 8),
                    _HeaderIconPill(
                      icon: Icons.tune_rounded,
                      tooltip: 'Settings',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const CitadelSettingsView(),
                          ),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // Hero Sculpted 3D Prism Crest & Brand Title
                Column(
                  children: [
                    const CitadelPrismCrest(size: 116),
                    const SizedBox(height: 16),
                    Text(
                      'PRISM CITADEL',
                      textAlign: TextAlign.center,
                      style: CitadelPalette.displayFont(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: CitadelPalette.charcoalInk,
                        letterSpacing: 2.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ARCHITECTURAL GEMSTONE 3D BREAKER',
                      textAlign: TextAlign.center,
                      style: CitadelPalette.bodyFont(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: CitadelPalette.brassTrim,
                        letterSpacing: 2.0,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Live High Score, Stars & Trophies Showcase Banner
                MarbleCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatBadge(
                          icon: Icons.emoji_events_rounded,
                          iconColor: CitadelPalette.topazGold,
                          label: 'HIGH SCORE',
                          value: _formatNumber(profile.highScore),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: CitadelPalette.mistDivider,
                      ),
                      Expanded(
                        child: _StatBadge(
                          icon: Icons.star_rounded,
                          iconColor: CitadelPalette.brassTrim,
                          label: 'STARS',
                          value: '${profile.totalStars}/$maxStars',
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: CitadelPalette.mistDivider,
                      ),
                      Expanded(
                        child: _StatBadge(
                          icon: Icons.military_tech_rounded,
                          iconColor: CitadelPalette.royalAmethyst,
                          label: 'TROPHIES',
                          value:
                              '${profile.unlockedTrophyIds.length}/${CitadelTrophiesCatalog.all.length}',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Primary CTA: Quick Play Campaign
                CitadelBevelButton(
                  label: 'PLAY CHAPTER ${profile.unlockedStage}',
                  subtitle:
                      '${currentChapter.title} • ${currentChapter.motif}',
                  icon: Icons.play_arrow_rounded,
                  backgroundColor: CitadelPalette.royalTeal,
                  bevelColor: const Color(0xFF072E2F),
                  onTap: () {
                    CitadelAudioEngine.instance.startBgm();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CitadelArenaView(
                          stageNumber: profile.unlockedStage,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 14),

                // Secondary CTA: Endless Citadel Mode
                CitadelBevelButton(
                  label: 'ENDLESS CITADEL',
                  subtitle: profile.endlessBestWave > 0
                      ? 'Best Wave ${profile.endlessBestWave} • ${_formatNumber(profile.endlessBestScore)} pts'
                      : 'Infinite escalating gemstone waves',
                  icon: Icons.all_inclusive_rounded,
                  backgroundColor: CitadelPalette.coralRuby,
                  bevelColor: CitadelPalette.rubyDark,
                  onTap: () {
                    CitadelAudioEngine.instance.startBgm();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CitadelArenaView(
                          endlessMode: true,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // 2x2 Architectural Navigation Grid
                Row(
                  children: [
                    Expanded(
                      child: _NavTileCard(
                        icon: Icons.grid_view_rounded,
                        accent: CitadelPalette.topazGold,
                        title: 'Chapters',
                        subtitle:
                            '${profile.unlockedStage}/${CitadelStages.totalCampaignStages} Unlocked',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CitadelLevelsView(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _NavTileCard(
                        icon: Icons.workspace_premium_rounded,
                        accent: CitadelPalette.royalAmethyst,
                        title: 'Trophy Room',
                        subtitle:
                            '${profile.unlockedTrophyIds.length} Earned',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CitadelTrophiesView(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: _NavTileCard(
                        icon: Icons.menu_book_rounded,
                        accent: CitadelPalette.botanicalJade,
                        title: 'How to Play',
                        subtitle: 'Gems & Relics',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CitadelGuideView(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _NavTileCard(
                        icon: Icons.settings_rounded,
                        accent: CitadelPalette.sapphireSlate,
                        title: 'Settings',
                        subtitle: 'Audio & Aim Guide',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CitadelSettingsView(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // Subtle Signature Footer
                Center(
                  child: Text(
                    'Crafted by Samiya (FA24-BCS-057) • PrismCitadel 3D Tabletop',
                    style: CitadelPalette.bodyFont(
                      fontSize: 11.5,
                      color: CitadelPalette.slateMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _formatNumber(int value) {
    final s = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(s[i]);
    }
    return buffer.toString();
  }
}

class _HeaderIconPill extends StatelessWidget {
  const _HeaderIconPill({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: CitadelPalette.crispIvory,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: CitadelPalette.travertineBorder),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: CitadelPalette.charcoalInk, size: 20),
          ),
        ),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: CitadelPalette.bodyFont(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: CitadelPalette.charcoalInk,
          ),
        ),
        Text(
          label,
          style: CitadelPalette.bodyFont(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: CitadelPalette.slateMuted,
            letterSpacing: 0.9,
          ),
        ),
      ],
    );
  }
}

class _NavTileCard extends StatelessWidget {
  const _NavTileCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: MarbleCard(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: CitadelPalette.bodyFont(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: CitadelPalette.charcoalInk,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: CitadelPalette.bodyFont(
                  fontSize: 11.5,
                  color: CitadelPalette.slateMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
