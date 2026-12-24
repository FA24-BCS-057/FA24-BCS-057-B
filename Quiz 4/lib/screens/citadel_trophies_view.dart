import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/citadel_palette.dart';
import '../data/citadel_persistence.dart';
import '../widgets/citadel_ui_components.dart';

class CitadelTrophiesView extends ConsumerWidget {
  const CitadelTrophiesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(citadelProfileProvider);
    const trophies = CitadelTrophiesCatalog.all;
    final unlockedCount = profile.unlockedTrophyIds.length;

    return Scaffold(
      backgroundColor: CitadelPalette.alabasterMarble,
      appBar: AppBar(title: const Text('TROPHY ROOM')),
      body: MarbleBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          children: [
            // Career Summary Banner
            MarbleCard(
              padding: const EdgeInsets.all(18),
              borderColor: CitadelPalette.brassTrim.withOpacity(0.65),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: CitadelPalette.topazGold,
                        size: 26,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'ARCHITECT CAREER HONORS',
                        style: CitadelPalette.displayFont(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: CitadelPalette.royalTeal,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$unlockedCount/${trophies.length}',
                        style: CitadelPalette.bodyFont(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: CitadelPalette.topazDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _CareerStat(
                        label: 'SHATTERED',
                        value: '${profile.careerBricksShattered}',
                      ),
                      _CareerStat(
                        label: 'MAX COMBO',
                        value: '×${profile.careerHighestCombo}',
                      ),
                      _CareerStat(
                        label: 'BEST WAVE',
                        value: '${profile.endlessBestWave}',
                      ),
                      _CareerStat(
                        label: 'RELICS',
                        value: '${profile.careerRelicsUsed}',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Trophy List
            ...trophies.map((trophy) {
              final unlocked = profile.unlockedTrophyIds.contains(trophy.id);
              final progress =
                  CitadelTrophiesCatalog.progressFor(trophy.id, profile);
              final ratio = (progress / trophy.targetCount).clamp(0.0, 1.0);
              final accent = Color(trophy.accentValue);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MarbleCard(
                  padding: const EdgeInsets.all(15),
                  borderColor: unlocked
                      ? accent.withOpacity(0.65)
                      : CitadelPalette.travertineBorder,
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: unlocked
                              ? accent.withOpacity(0.16)
                              : CitadelPalette.warmLimestone,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: unlocked
                                ? accent
                                : CitadelPalette.travertineBorder,
                            width: 1.4,
                          ),
                        ),
                        child: Icon(
                          unlocked
                              ? Icons.military_tech_rounded
                              : Icons.lock_outline_rounded,
                          color: unlocked ? accent : CitadelPalette.slateMuted,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    trophy.title,
                                    style: CitadelPalette.bodyFont(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: CitadelPalette.charcoalInk,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: unlocked
                                        ? accent
                                        : CitadelPalette.warmLimestone,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    unlocked ? 'UNLOCKED' : trophy.badgeLabel,
                                    style: CitadelPalette.bodyFont(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                      color: unlocked
                                          ? CitadelPalette.crispIvory
                                          : CitadelPalette.slateMuted,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              trophy.description,
                              style: CitadelPalette.bodyFont(
                                fontSize: 12,
                                color: CitadelPalette.slateMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: unlocked ? 1.0 : ratio,
                                minHeight: 6,
                                backgroundColor: CitadelPalette.warmLimestone,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  unlocked ? accent : CitadelPalette.brassTrim,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _CareerStat extends StatelessWidget {
  const _CareerStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: CitadelPalette.bodyFont(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: CitadelPalette.charcoalInk,
          ),
        ),
        Text(
          label,
          style: CitadelPalette.bodyFont(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: CitadelPalette.slateMuted,
            letterSpacing: 0.7,
          ),
        ),
      ],
    );
  }
}
