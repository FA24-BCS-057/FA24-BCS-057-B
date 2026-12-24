import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/citadel_palette.dart';
import '../data/citadel_models.dart';
import '../data/citadel_persistence.dart';
import '../data/citadel_stages.dart';
import '../engine/citadel_physics_controller.dart';
import '../widgets/citadel_board_painter.dart';
import '../widgets/citadel_ui_components.dart';

class CitadelArenaView extends ConsumerStatefulWidget {
  const CitadelArenaView({
    super.key,
    this.stageNumber = 1,
    this.endlessMode = false,
    this.controllerOverride,
    this.enableTicker = true,
  });

  final int stageNumber;
  final bool endlessMode;
  final CitadelPhysicsController? controllerOverride;
  final bool enableTicker;

  @override
  ConsumerState<CitadelArenaView> createState() => _CitadelArenaViewState();
}

class _CitadelArenaViewState extends ConsumerState<CitadelArenaView>
    with SingleTickerProviderStateMixin {
  late CitadelPhysicsController _controller;
  late bool _ownsController;
  Ticker? _ticker;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controllerOverride == null;
    _controller = widget.controllerOverride ??
        CitadelPhysicsController(
          stageNumber: widget.stageNumber,
          endlessMode: widget.endlessMode,
          onRunFinished: _handleRunFinished,
        );

    final profile = ref.read(citadelProfileProvider);
    _controller.aimReflectionEnabled = profile.aimReflectionEnabled;

    if (widget.enableTicker) {
      _ticker = createTicker(_onTick)..start();
    }
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = (elapsed - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = elapsed;
    _controller.step(dt);
  }

  void _handleRunFinished(CitadelRunOutcome outcome) {
    if (!mounted) return;
    final notifier = ref.read(citadelProfileProvider.notifier);
    if (!outcome.isEndless && outcome.cleared) {
      notifier.recordCampaignClear(
        stageNumber: outcome.stageNumber,
        score: outcome.score,
        stars: outcome.stars,
        bricksShattered: outcome.bricksShattered,
        maxCombo: outcome.maxCombo,
        relicsUsed: outcome.relicsUsed,
      );
    } else {
      notifier.recordRunSummary(
        isEndless: outcome.isEndless,
        score: outcome.score,
        waveReached: outcome.waveReached,
        bricksShattered: outcome.bricksShattered,
        maxCombo: outcome.maxCombo,
        relicsUsed: outcome.relicsUsed,
      );
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  Offset _toLogicalBoard(Offset localPos, Size boxSize) {
    final scaleX = boxSize.width / CitadelPhysicsController.boardWidth;
    final scaleY = boxSize.height / CitadelPhysicsController.boardHeight;
    final scale = math.min(scaleX, scaleY);
    final boardW = CitadelPhysicsController.boardWidth * scale;
    final boardH = CitadelPhysicsController.boardHeight * scale;
    final dx = (boxSize.width - boardW) / 2;
    final dy = (boxSize.height - boardH) / 2;
    return Offset(
      ((localPos.dx - dx) / scale)
          .clamp(0.0, CitadelPhysicsController.boardWidth),
      ((localPos.dy - dy) / scale)
          .clamp(0.0, CitadelPhysicsController.boardHeight),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(citadelProfileProvider);
    _controller.aimReflectionEnabled = profile.aimReflectionEnabled;

    return Scaffold(
      backgroundColor: CitadelPalette.alabasterMarble,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final bestScore = _controller.isEndless
                ? math.max(profile.endlessBestScore, _controller.score)
                : math.max(profile.highScore, _controller.score);

            return Stack(
              children: [
                Column(
                  children: [
                    // Top Editorial HUD Strip
                    _ArenaTopHud(
                      controller: _controller,
                      bestScore: bestScore,
                      soundEnabled: profile.sfxEnabled,
                      onToggleSound: () {
                        ref
                            .read(citadelProfileProvider.notifier)
                            .toggleSfx(!profile.sfxEnabled);
                      },
                      onPause: () => _controller.togglePause(true),
                    ),

                    // Central 3D Marble Tabletop Board
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final boxSize = Size(
                              constraints.maxWidth,
                              constraints.maxHeight,
                            );
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (details) => _controller.startAim(
                                _toLogicalBoard(details.localPosition, boxSize),
                              ),
                              onPanUpdate: (details) => _controller.updateAim(
                                _toLogicalBoard(details.localPosition, boxSize),
                              ),
                              onPanEnd: (_) => _controller.releaseAim(),
                              onPanCancel: () => _controller.cancelAim(),
                              child: CustomPaint(
                                size: boxSize,
                                painter: CitadelBoardPainter(
                                  controller: _controller,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    // Bottom Tactical Relics & Volley Controls Dock
                    _ArenaBottomDock(controller: _controller),
                  ],
                ),

                // Pause Overlay
                if (_controller.isPaused)
                  _PauseOverlay(
                    controller: _controller,
                    soundEnabled: profile.sfxEnabled,
                    onToggleSound: () {
                      ref
                          .read(citadelProfileProvider.notifier)
                          .toggleSfx(!profile.sfxEnabled);
                    },
                    onExit: () => Navigator.of(context).pop(),
                  ),

                // Stage Victory Overlay
                if (_controller.phase == ArenaPhase.stageCleared)
                  _StageVictoryOverlay(
                    controller: _controller,
                    highScore: math.max(profile.highScore, _controller.score),
                    onNextStage: _controller.currentStageNumber <
                            CitadelStages.totalCampaignStages
                        ? () {
                            _controller
                                .startStage(_controller.currentStageNumber + 1);
                          }
                        : null,
                    onReplay: () => _controller.restart(),
                    onHome: () => Navigator.of(context).pop(),
                  ),

                // Game Over Overlay
                if (_controller.phase == ArenaPhase.citadelFallen)
                  _CitadelFallenOverlay(
                    controller: _controller,
                    highScore: bestScore,
                    onRestart: () => _controller.restart(),
                    onHome: () => Navigator.of(context).pop(),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ArenaTopHud extends StatelessWidget {
  const _ArenaTopHud({
    required this.controller,
    required this.bestScore,
    required this.soundEnabled,
    required this.onToggleSound,
    required this.onPause,
  });

  final CitadelPhysicsController controller;
  final int bestScore;
  final bool soundEnabled;
  final VoidCallback onToggleSound;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Row(
        children: [
          _HudCircleAction(
            icon: Icons.pause_rounded,
            tooltip: 'Pause',
            onTap: onPause,
          ),
          const SizedBox(width: 8),

          // Score & Best Score marble pill
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: CitadelPalette.crispIvory,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: CitadelPalette.travertineBorder),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x101D2929),
                    offset: Offset(0, 3),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'SCORE',
                          style: CitadelPalette.bodyFont(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: CitadelPalette.slateMuted,
                            letterSpacing: 0.9,
                          ),
                        ),
                        Text(
                          '${controller.score}',
                          style: CitadelPalette.bodyFont(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: CitadelPalette.charcoalInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 26,
                    color: CitadelPalette.mistDivider,
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        controller.turnCombo >= 3 ? 'COMBO' : 'BEST',
                        style: CitadelPalette.bodyFont(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: controller.turnCombo >= 3
                              ? CitadelPalette.topazDark
                              : CitadelPalette.slateMuted,
                          letterSpacing: 0.9,
                        ),
                      ),
                      Text(
                        controller.turnCombo >= 3
                            ? '×${controller.turnCombo}'
                            : '$bestScore',
                        style: CitadelPalette.bodyFont(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: controller.turnCombo >= 3
                              ? CitadelPalette.coralRuby
                              : CitadelPalette.royalTeal,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8),

          // 2x Speed Toggle
          _HudCircleAction(
            icon: Icons.fast_forward_rounded,
            label: controller.isTurboSpeed ? '2×' : '1×',
            active: controller.isTurboSpeed,
            tooltip: 'Turbo Speed',
            onTap: controller.toggleTurboSpeed,
          ),
          const SizedBox(width: 6),

          // Sound Toggle
          _HudCircleAction(
            icon: soundEnabled
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
            tooltip: 'Toggle Sound',
            onTap: onToggleSound,
          ),
        ],
      ),
    );
  }
}

class _HudCircleAction extends StatelessWidget {
  const _HudCircleAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.label,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final String? label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? CitadelPalette.royalTeal : CitadelPalette.crispIvory,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: active
                ? CitadelPalette.royalTeal
                : CitadelPalette.travertineBorder,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: 44,
            padding: EdgeInsets.symmetric(horizontal: label != null ? 10 : 11),
            alignment: Alignment.center,
            child: label != null
                ? Text(
                    label!,
                    style: CitadelPalette.bodyFont(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: active
                          ? CitadelPalette.crispIvory
                          : CitadelPalette.charcoalInk,
                    ),
                  )
                : Icon(
                    icon,
                    size: 20,
                    color: active
                        ? CitadelPalette.crispIvory
                        : CitadelPalette.charcoalInk,
                  ),
          ),
        ),
      ),
    );
  }
}

class _ArenaBottomDock extends StatelessWidget {
  const _ArenaBottomDock({required this.controller});

  final CitadelPhysicsController controller;

  @override
  Widget build(BuildContext context) {
    final solarCharges =
        controller.relicCharges[TacticalRelic.solarDoubleStrike] ?? 0;
    final surgeCharges =
        controller.relicCharges[TacticalRelic.volleySurge] ?? 0;
    final tremorCharges =
        controller.relicCharges[TacticalRelic.earthTremor] ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Row(
        children: [
          // Sphere Volley Counter Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: CitadelPalette.crispIvory,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: CitadelPalette.travertineBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'SPHERES',
                  style: CitadelPalette.bodyFont(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: CitadelPalette.slateMuted,
                    letterSpacing: 0.7,
                  ),
                ),
                Text(
                  '×${controller.totalVolleyBalls}',
                  style: CitadelPalette.bodyFont(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: CitadelPalette.royalTeal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Tactical Relic 1: Solar 2x
          Expanded(
            child: _RelicDockButton(
              icon: Icons.wb_sunny_rounded,
              label: 'Solar 2×',
              charges: solarCharges,
              accent: CitadelPalette.topazGold,
              activeHighlight: controller.solarStrikeActive,
              onTap: solarCharges > 0 && !controller.solarStrikeActive
                  ? () =>
                      controller.activateRelic(TacticalRelic.solarDoubleStrike)
                  : null,
            ),
          ),
          const SizedBox(width: 7),

          // Tactical Relic 2: +5 Volley Surge
          Expanded(
            child: _RelicDockButton(
              icon: Icons.grain_rounded,
              label: '+5 Surge',
              charges: surgeCharges,
              accent: CitadelPalette.botanicalJade,
              onTap: surgeCharges > 0
                  ? () => controller.activateRelic(TacticalRelic.volleySurge)
                  : null,
            ),
          ),
          const SizedBox(width: 7),

          // Tactical Relic 3: Earth Tremor OR Recall Spheres during active volley
          Expanded(
            child: controller.phase == ArenaPhase.volley
                ? _RelicDockButton(
                    icon: Icons.south_rounded,
                    label: 'Recall',
                    charges: null,
                    accent: CitadelPalette.royalTeal,
                    activeHighlight: true,
                    onTap: controller.recallSpheres,
                  )
                : _RelicDockButton(
                    icon: Icons.bolt_rounded,
                    label: 'Tremor',
                    charges: tremorCharges,
                    accent: CitadelPalette.coralRuby,
                    onTap: tremorCharges > 0
                        ? () =>
                            controller.activateRelic(TacticalRelic.earthTremor)
                        : null,
                  ),
          ),
        ],
      ),
    );
  }
}

class _RelicDockButton extends StatelessWidget {
  const _RelicDockButton({
    required this.icon,
    required this.label,
    required this.charges,
    required this.accent,
    required this.onTap,
    this.activeHighlight = false,
  });

  final IconData icon;
  final String label;
  final int? charges;
  final Color accent;
  final VoidCallback? onTap;
  final bool activeHighlight;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null || activeHighlight;
    return Opacity(
      opacity: enabled ? 1.0 : 0.44,
      child: Material(
        color: activeHighlight ? accent : CitadelPalette.crispIvory,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: activeHighlight ? accent : accent.withOpacity(0.55),
            width: 1.4,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 16,
                      color: activeHighlight
                          ? CitadelPalette.crispIvory
                          : accent,
                    ),
                    if (charges != null) ...[
                      const SizedBox(width: 4),
                      Text(
                        '×$charges',
                        style: CitadelPalette.bodyFont(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: activeHighlight
                              ? CitadelPalette.crispIvory
                              : CitadelPalette.charcoalInk,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CitadelPalette.bodyFont(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: activeHighlight
                        ? CitadelPalette.crispIvory
                        : CitadelPalette.charcoalInk,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({
    required this.controller,
    required this.soundEnabled,
    required this.onToggleSound,
    required this.onExit,
  });

  final CitadelPhysicsController controller;
  final bool soundEnabled;
  final VoidCallback onToggleSound;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0x881D2929),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: MarbleCard(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'GAME PAUSED',
              textAlign: TextAlign.center,
              style: CitadelPalette.displayFont(
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              controller.isEndless
                  ? 'Endless Citadel • Wave ${controller.wave}'
                  : 'Chapter ${controller.currentStageNumber} • ${controller.currentStage?.title ?? ''}',
              textAlign: TextAlign.center,
              style: CitadelPalette.bodyFont(
                fontSize: 13,
                color: CitadelPalette.slateMuted,
              ),
            ),
            const SizedBox(height: 20),
            CitadelBevelButton(
              label: 'RESUME',
              icon: Icons.play_arrow_rounded,
              onTap: () => controller.togglePause(false),
            ),
            const SizedBox(height: 12),
            CitadelBevelButton(
              label: 'RESTART',
              icon: Icons.refresh_rounded,
              backgroundColor: CitadelPalette.topazGold,
              bevelColor: CitadelPalette.topazDark,
              onTap: () => controller.restart(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onToggleSound,
                    icon: Icon(
                      soundEnabled
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      size: 18,
                    ),
                    label: Text(soundEnabled ? 'SFX On' : 'SFX Off'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CitadelPalette.charcoalInk,
                      side: const BorderSide(
                          color: CitadelPalette.travertineBorder),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onExit,
                    icon: const Icon(Icons.home_rounded, size: 18),
                    label: const Text('Citadel'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CitadelPalette.coralRuby,
                      side: BorderSide(
                        color: CitadelPalette.coralRuby.withOpacity(0.4),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StageVictoryOverlay extends StatelessWidget {
  const _StageVictoryOverlay({
    required this.controller,
    required this.highScore,
    required this.onNextStage,
    required this.onReplay,
    required this.onHome,
  });

  final CitadelPhysicsController controller;
  final int highScore;
  final VoidCallback? onNextStage;
  final VoidCallback onReplay;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0x8A1D2929),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: MarbleCard(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        borderColor: CitadelPalette.brassTrim,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: CitadelPrismCrest(size: 74)),
            const SizedBox(height: 12),
            Text(
              'CHAPTER CLEARED!',
              textAlign: TextAlign.center,
              style: CitadelPalette.displayFont(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: CitadelPalette.royalTeal,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Chapter ${controller.currentStageNumber} • ${controller.currentStage?.title ?? ''}',
              textAlign: TextAlign.center,
              style: CitadelPalette.bodyFont(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: CitadelPalette.slateMuted,
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: CitadelStarRow(
                earned: controller.earnedStars,
                iconSize: 40,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: CitadelPalette.alabasterMarble,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: CitadelPalette.travertineBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _OverlayMetric(label: 'SCORE', value: '${controller.score}'),
                  _OverlayMetric(label: 'HIGH SCORE', value: '$highScore'),
                  _OverlayMetric(
                    label: 'MAX COMBO',
                    value: '×${controller.maxCombo}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (onNextStage != null) ...[
              CitadelBevelButton(
                label: 'NEXT CHAPTER',
                icon: Icons.arrow_forward_rounded,
                backgroundColor: CitadelPalette.royalTeal,
                bevelColor: const Color(0xFF072E2F),
                onTap: onNextStage,
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: CitadelBevelButton(
                    label: 'REPLAY',
                    icon: Icons.refresh_rounded,
                    compact: true,
                    backgroundColor: CitadelPalette.topazGold,
                    bevelColor: CitadelPalette.topazDark,
                    onTap: onReplay,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CitadelBevelButton(
                    label: 'HOME',
                    icon: Icons.home_rounded,
                    compact: true,
                    backgroundColor: CitadelPalette.warmLimestone,
                    bevelColor: CitadelPalette.travertineBorder,
                    foregroundColor: CitadelPalette.charcoalInk,
                    onTap: onHome,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CitadelFallenOverlay extends StatelessWidget {
  const _CitadelFallenOverlay({
    required this.controller,
    required this.highScore,
    required this.onRestart,
    required this.onHome,
  });

  final CitadelPhysicsController controller;
  final int highScore;
  final VoidCallback onRestart;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0x8C1D2929),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: MarbleCard(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        borderColor: CitadelPalette.coralRuby,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.shield_outlined,
              size: 52,
              color: CitadelPalette.coralRuby,
            ),
            const SizedBox(height: 10),
            Text(
              'CITADEL BREACHED',
              textAlign: TextAlign.center,
              style: CitadelPalette.displayFont(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: CitadelPalette.rubyDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              controller.isEndless
                  ? 'Endless Run ended at Wave ${controller.wave}'
                  : 'Gemstones reached the Citadel threshold',
              textAlign: TextAlign.center,
              style: CitadelPalette.bodyFont(
                fontSize: 13,
                color: CitadelPalette.slateMuted,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: CitadelPalette.alabasterMarble,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: CitadelPalette.travertineBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _OverlayMetric(label: 'SCORE', value: '${controller.score}'),
                  _OverlayMetric(label: 'BEST', value: '$highScore'),
                  _OverlayMetric(
                    label: 'SHATTERED',
                    value: '${controller.bricksShattered}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            CitadelBevelButton(
              label: 'TRY AGAIN',
              icon: Icons.refresh_rounded,
              backgroundColor: CitadelPalette.coralRuby,
              bevelColor: CitadelPalette.rubyDark,
              onTap: onRestart,
            ),
            const SizedBox(height: 10),
            CitadelBevelButton(
              label: 'RETURN TO CITADEL',
              icon: Icons.home_rounded,
              compact: true,
              backgroundColor: CitadelPalette.warmLimestone,
              bevelColor: CitadelPalette.travertineBorder,
              foregroundColor: CitadelPalette.charcoalInk,
              onTap: onHome,
            ),
          ],
        ),
      ),
    );
  }
}

class _OverlayMetric extends StatelessWidget {
  const _OverlayMetric({required this.label, required this.value});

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
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: CitadelPalette.charcoalInk,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: CitadelPalette.bodyFont(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: CitadelPalette.slateMuted,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}
