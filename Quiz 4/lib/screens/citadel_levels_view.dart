import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/citadel_palette.dart';
import '../data/citadel_models.dart';
import '../data/citadel_persistence.dart';
import '../data/citadel_stages.dart';
import '../widgets/citadel_ui_components.dart';
import 'citadel_arena_view.dart';

class CitadelLevelsView extends ConsumerWidget {
  const CitadelLevelsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(citadelProfileProvider);
    final stages = CitadelStages.allStages;
    final maxStars = stages.length * 3;

    return Scaffold(
      backgroundColor: CitadelPalette.alabasterMarble,
      appBar: AppBar(
        title: const Text('CITADEL CHAPTERS'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: CitadelPalette.crispIvory,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: CitadelPalette.travertineBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: CitadelPalette.topazGold,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${profile.totalStars}/$maxStars',
                      style: CitadelPalette.bodyFont(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: MarbleBackdrop(
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 0.90,
          ),
          itemCount: stages.length,
          itemBuilder: (context, index) {
            final stage = stages[index];
            final unlocked = stage.stageNumber <= profile.unlockedStage;
            final stars = profile.stageStars[stage.stageNumber] ?? 0;
            final bestScore = profile.stageBestScores[stage.stageNumber] ?? 0;

            return _StageArchitecturalCard(
              stage: stage,
              unlocked: unlocked,
              stars: stars,
              bestScore: bestScore,
              onTap: unlocked
                  ? () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CitadelArenaView(
                            stageNumber: stage.stageNumber,
                          ),
                        ),
                      );
                    }
                  : null,
            );
          },
        ),
      ),
    );
  }
}

class _StageArchitecturalCard extends StatelessWidget {
  const _StageArchitecturalCard({
    required this.stage,
    required this.unlocked,
    required this.stars,
    required this.bestScore,
    required this.onTap,
  });

  final StageBlueprint stage;
  final bool unlocked;
  final int stars;
  final int bestScore;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accentColors = [
      CitadelPalette.botanicalJade,
      CitadelPalette.topazGold,
      CitadelPalette.royalTeal,
      CitadelPalette.royalAmethyst,
      CitadelPalette.coralRuby,
      CitadelPalette.sapphireSlate,
    ];
    final accent = accentColors[(stage.stageNumber - 1) % accentColors.length];

    return Opacity(
      opacity: unlocked ? 1.0 : 0.56,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: MarbleCard(
            padding: const EdgeInsets.all(14),
            borderColor: unlocked
                ? accent.withOpacity(0.45)
                : CitadelPalette.travertineBorder,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: unlocked ? accent : CitadelPalette.warmLimestone,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'CH ${stage.stageNumber.toString().padLeft(2, '0')}',
                        style: CitadelPalette.bodyFont(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: unlocked
                              ? CitadelPalette.crispIvory
                              : CitadelPalette.slateMuted,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      unlocked
                          ? Icons.play_circle_fill_rounded
                          : Icons.lock_rounded,
                      size: 20,
                      color: unlocked ? accent : CitadelPalette.slateMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  stage.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CitadelPalette.displayFont(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: CitadelPalette.charcoalInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  stage.motif,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CitadelPalette.bodyFont(
                    fontSize: 11.5,
                    color: CitadelPalette.slateMuted,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 9,
                      color: CitadelPalette.roseGoldRim.withOpacity(0.85),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${stage.startingBalls} Spheres',
                      style: CitadelPalette.bodyFont(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: CitadelPalette.slateMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    CitadelStarRow(earned: stars, iconSize: 17),
                    const Spacer(),
                    if (bestScore > 0)
                      Text(
                        '$bestScore',
                        style: CitadelPalette.bodyFont(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: CitadelPalette.royalTeal,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
