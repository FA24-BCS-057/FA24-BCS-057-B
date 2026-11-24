// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'controllers/chroma_game_controller_057.dart';
import 'models/chroma_vial_models_057.dart';
import 'services/chroma_stage_builder_057.dart';
import 'widgets/crystal_vial_painter_057.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => ChromaGameController057(),
      child: const ChromaPourStudio057App(),
    ),
  );
}

enum ChromaScreen057 {
  home,
  play,
  stages,
  medals,
  guide,
  settings,
}

class ChromaPourStudio057App extends StatelessWidget {
  final ChromaScreen057 initialScreen;
  final bool showVictoryOnLaunch;

  const ChromaPourStudio057App({
    super.key,
    this.initialScreen = ChromaScreen057.home,
    this.showVictoryOnLaunch = false,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ChromaPour Studio 057 — Jade Zen Apothecary Water Sort',
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0E2119),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF34D399),
          secondary: Color(0xFFF4A261),
          surface: Color(0xFF17382B),
        ),
      ),
      home: ChromaStudioShell057(
        initialScreen: initialScreen,
        showVictoryOnLaunch: showVictoryOnLaunch,
      ),
    );
  }
}

class ChromaStudioShell057 extends StatefulWidget {
  final ChromaScreen057 initialScreen;
  final bool showVictoryOnLaunch;

  const ChromaStudioShell057({
    super.key,
    this.initialScreen = ChromaScreen057.home,
    this.showVictoryOnLaunch = false,
  });

  @override
  State<ChromaStudioShell057> createState() => _ChromaStudioShell057State();
}

class _ChromaStudioShell057State extends State<ChromaStudioShell057>
    with TickerProviderStateMixin {
  late ChromaScreen057 _activeScreen;
  late AnimationController _rippleCtrl;
  late AnimationController _pourFlightCtrl;
  bool _previewVictory = false;
  bool _wasPouring = false;

  @override
  void initState() {
    super.initState();
    _activeScreen = widget.initialScreen;
    _previewVictory = widget.showVictoryOnLaunch;
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _pourFlightCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
  }

  @override
  void dispose() {
    _rippleCtrl.dispose();
    _pourFlightCtrl.dispose();
    super.dispose();
  }

  void _switchScreen(ChromaScreen057 target) {
    context.read<ChromaGameController057>().audio.tapButton();
    setState(() {
      _activeScreen = target;
      if (target != ChromaScreen057.play) {
        _previewVictory = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<ChromaGameController057>();
    if (ctrl.isAnimatingPour && !_wasPouring) {
      _wasPouring = true;
      _pourFlightCtrl.forward(from: 0.0);
    } else if (!ctrl.isAnimatingPour && _wasPouring) {
      _wasPouring = false;
      _pourFlightCtrl.reset();
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF0E2119),
            Color(0xFF17382B),
            Color(0xFF1F4736),
            Color(0xFF0C1C15),
          ],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: _renderBody(ctrl),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _renderBody(ChromaGameController057 ctrl) {
    switch (_activeScreen) {
      case ChromaScreen057.home:
        return _buildHomeMenu(ctrl);
      case ChromaScreen057.play:
        return _buildGameplayArena(ctrl);
      case ChromaScreen057.stages:
        return _buildStageGallery(ctrl);
      case ChromaScreen057.medals:
        return _buildAchievementsGallery(ctrl);
      case ChromaScreen057.guide:
        return _buildHowToPlayGuide(ctrl);
      case ChromaScreen057.settings:
        return _buildSettingsPanel(ctrl);
    }
  }

  // ==================== 1. HOME SCREEN & MAIN MENU ====================

  Widget _buildHomeMenu(ChromaGameController057 ctrl) {
    final showcaseVials = [
      const CrystalVial057(
        vialId: 201,
        segments: [
          PotionHue057.crimsonRose,
          PotionHue057.oceanAzure,
          PotionHue057.mintJade,
          PotionHue057.amberGold,
        ],
      ),
      const CrystalVial057(
        vialId: 202,
        segments: [
          PotionHue057.mintJade,
          PotionHue057.mintJade,
          PotionHue057.mintJade,
          PotionHue057.mintJade,
        ],
      ),
      const CrystalVial057(
        vialId: 203,
        segments: [
          PotionHue057.coralSunset,
          PotionHue057.lavenderViolet,
          PotionHue057.turquoiseSky,
        ],
      ),
    ];

    return SingleChildScrollView(
      key: const ValueKey('home_057'),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF34D399).withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: const Color(0xFF6EE7B7).withOpacity(0.55)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.spa_rounded,
                        size: 15, color: Color(0xFF6EE7B7)),
                    SizedBox(width: 6),
                    Text(
                      'SAMIYA • FA24-BCS-057 • QUIZ 3',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFD1FAE5),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4A261).withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: const Color(0xFFF4A261).withOpacity(0.6)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.stars_rounded,
                        size: 16, color: Color(0xFFF4A261)),
                    const SizedBox(width: 4),
                    Text(
                      '${ctrl.totalStars} Stars • Stage ${ctrl.activeStage}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFEF3C7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                Color(0xFFD1FAE5),
                Color(0xFF6EE7B7),
                Color(0xFFF4A261),
              ],
            ).createShader(bounds),
            child: const Text(
              'CHROMAPOUR STUDIO',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 29,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.6,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'JADE BAMBOO & SAKURA APOTHECARY • WATER SORT PUZZLE',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFFA7F3D0),
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 18),
          AnimatedBuilder(
            animation: _rippleCtrl,
            builder: (context, _) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF153226).withOpacity(0.92),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: const Color(0xFF34D399).withOpacity(0.45),
                    width: 1.4,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(showcaseVials.length, (i) {
                        return SizedBox(
                          width: 62,
                          height: 138,
                          child: CustomPaint(
                            painter: CrystalBottlePainter057(
                              vial: showcaseVials[i],
                              isPicked: i == 0,
                              isHinted: false,
                              isActivePour: true,
                              ripplePhase: _rippleCtrl.value,
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 6,
                      width: 240,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF065F46),
                            Color(0xFFF4A261),
                            Color(0xFF065F46),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => _switchScreen(ChromaScreen057.play),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF10B981), Color(0xFF059669)],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF10B981).withOpacity(0.32),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.play_arrow_rounded,
                        color: Color(0xFFFEF3C7), size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PLAY GAME • STAGE ${ctrl.activeStage}',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Resume ${ctrl.stageConfig.stageTitle} (${ctrl.stageConfig.tierLabel})',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      color: Colors.white, size: 16),
                ],
              ),
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: _buildHomeNavCard(
                  title: 'Level Selection',
                  subtitle: '${ctrl.clearedStages.length}/20 Stages',
                  icon: Icons.apps_rounded,
                  accent: const Color(0xFF6EE7B7),
                  onTap: () => _switchScreen(ChromaScreen057.stages),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _buildHomeNavCard(
                  title: 'Achievements',
                  subtitle: '${ctrl.totalStars} Stars Earned',
                  icon: Icons.workspace_premium_rounded,
                  accent: const Color(0xFFF4A261),
                  onTap: () => _switchScreen(ChromaScreen057.medals),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: _buildHomeNavCard(
                  title: 'How to Play',
                  subtitle: 'Sorting Rules & Guide',
                  icon: Icons.help_center_rounded,
                  accent: const Color(0xFFFDE047),
                  onTap: () => _switchScreen(ChromaScreen057.guide),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _buildHomeNavCard(
                  title: 'Settings',
                  subtitle: 'Music, SFX & Haptics',
                  icon: Icons.settings_suggest_rounded,
                  accent: const Color(0xFFE76F51),
                  onTap: () => _switchScreen(ChromaScreen057.settings),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _promptExitDialog,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFF4A261),
                side: const BorderSide(color: Color(0xFFE76F51)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.logout_rounded, size: 19),
              label: const Text(
                'EXIT STUDIO',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeNavCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF153226).withOpacity(0.95),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withOpacity(0.45)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFD1FAE5),
                    ),
                  ),
                  Text(
                    subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFA7F3D0),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== 2. GAMEPLAY SCREEN WITH TRUE FLIGHT & STREAM ENGINE ====================

  Widget _buildGameplayArena(ChromaGameController057 ctrl) {
    final cfg = ctrl.stageConfig;
    final rec = ctrl.recordMoves[ctrl.activeStage];
    final showWin = ctrl.isStageComplete || _previewVictory;

    return Stack(
      key: const ValueKey('play_057'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              // Top Gameplay Bar
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF153226).withOpacity(0.95),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: const Color(0xFF34D399).withOpacity(0.45)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Home Menu',
                      onPressed: () => _switchScreen(ChromaScreen057.home),
                      icon: const Icon(Icons.home_rounded,
                          color: Color(0xFF6EE7B7)),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            'STAGE ${ctrl.activeStage} • ${cfg.stageTitle.toUpperCase()}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFD1FAE5),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildPillTag(
                                'MOVES: ${ctrl.movesUsed}',
                                const Color(0xFF6EE7B7),
                              ),
                              const SizedBox(width: 6),
                              _buildPillTag(
                                rec != null
                                    ? 'BEST: $rec'
                                    : 'TARGET: ${cfg.targetMoves}',
                                const Color(0xFFF4A261),
                              ),
                              const SizedBox(width: 6),
                              _buildPillTag(
                                cfg.tierLabel.toUpperCase(),
                                const Color(0xFFFDE047),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Pause Game',
                      onPressed: () => _openPauseDialog(ctrl),
                      icon: const Icon(Icons.pause_circle_filled_rounded,
                          color: Color(0xFFF4A261), size: 28),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10281E),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: const Color(0xFF34D399).withOpacity(0.28)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.water_drop_rounded,
                        size: 16, color: Color(0xFF6EE7B7)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ctrl.guidanceMessage,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFD1FAE5),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Interactive 2-Row Bamboo Shelf & Flask Flight Arena
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return AnimatedBuilder(
                      animation: Listenable.merge([
                        _rippleCtrl,
                        _pourFlightCtrl,
                      ]),
                      builder: (context, _) {
                        return _buildInteractiveFlaskArena(
                          ctrl,
                          constraints.biggest,
                        );
                      },
                    );
                  },
                ),
              ),
              // Bottom Controls Bar (Undo, Restart, Hint, Add Tube)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF153226).withOpacity(0.95),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                      color: const Color(0xFF34D399).withOpacity(0.45)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildBottomAction(
                      label: 'Undo (${ctrl.history.length})',
                      icon: Icons.undo_rounded,
                      color: const Color(0xFF6EE7B7),
                      onTap: ctrl.undoStep,
                    ),
                    _buildBottomAction(
                      label: 'Restart',
                      icon: Icons.replay_rounded,
                      color: const Color(0xFFE76F51),
                      onTap: ctrl.restartStage,
                    ),
                    _buildBottomAction(
                      label: 'Hint',
                      icon: Icons.tips_and_updates_rounded,
                      color: const Color(0xFFF4A261),
                      onTap: ctrl.requestHint,
                    ),
                    _buildBottomAction(
                      label: 'Add Tube (${2 - ctrl.helperVialsAdded})',
                      icon: Icons.add_circle_rounded,
                      color: const Color(0xFFFDE047),
                      onTap: ctrl.addExtraEmptyVial,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (showWin) _buildStageCompleteModal(ctrl),
      ],
    );
  }

  Widget _buildInteractiveFlaskArena(
    ChromaGameController057 ctrl,
    Size arenaSize,
  ) {
    final count = ctrl.vials.length;
    final topRowCount = count <= 5 ? count : (count + 1) ~/ 2;
    final bottomRowCount = count - topRowCount;

    const itemW = 76.0;
    const itemH = 204.0;

    final row1Y = bottomRowCount == 0
        ? (arenaSize.height - itemH) / 2
        : (arenaSize.height * 0.25 - itemH / 2).clamp(4.0, arenaSize.height);
    final row2Y =
        (arenaSize.height * 0.73 - itemH / 2).clamp(row1Y + 185.0, arenaSize.height);

    Offset slotOffset(int index) {
      final isTop = index < topRowCount;
      final rowTotal = isTop ? topRowCount : bottomRowCount;
      final col = isTop ? index : (index - topRowCount);
      final gap =
          ((arenaSize.width - rowTotal * itemW) / (rowTotal + 1)).clamp(6.0, 26.0);
      final rowW = rowTotal * itemW + (rowTotal - 1) * gap;
      final startX = (arenaSize.width - rowW) / 2;
      final x = startX + col * (itemW + gap);
      final y = isTop ? row1Y : row2Y;
      return Offset(x, y);
    }

    final animT = _pourFlightCtrl.value;
    double flightBlend = 0.0;
    double streamFrac = 0.0;
    bool streamVisible = false;

    if (ctrl.isAnimatingPour) {
      if (animT < 0.24) {
        flightBlend = Curves.easeOutCubic.transform(animT / 0.24);
      } else if (animT <= 0.82) {
        flightBlend = 1.0;
        streamVisible = true;
        streamFrac = ((animT - 0.24) / 0.58).clamp(0.0, 1.0);
      } else {
        flightBlend =
            1.0 - Curves.easeInOutCubic.transform((animT - 0.82) / 0.18);
      }
    }

    final children = <Widget>[];

    // Bamboo shelf planks under top and bottom rows
    children.add(
      Positioned(
        left: 24,
        right: 24,
        top: row1Y + 180,
        child: Container(
          height: 6,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Colors.transparent,
                Color(0xFF065F46),
                Color(0xFFF4A261),
                Color(0xFF065F46),
                Colors.transparent,
              ],
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
    if (bottomRowCount > 0) {
      children.add(
        Positioned(
          left: 24,
          right: 24,
          top: row2Y + 180,
          child: Container(
            height: 6,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Colors.transparent,
                  Color(0xFF065F46),
                  Color(0xFFF4A261),
                  Color(0xFF065F46),
                  Colors.transparent,
                ],
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      );
    }

    Offset? spoutPoint;
    Offset? targetPoint;

    final order = List<int>.generate(count, (i) => i);
    if (ctrl.isAnimatingPour && ctrl.pourDonorIndex != null) {
      order.remove(ctrl.pourDonorIndex);
      order.add(ctrl.pourDonorIndex!);
    }

    for (final idx in order) {
      final vial = ctrl.vials[idx];
      final home = slotOffset(idx);
      Offset pos = home;
      double tilt = 0.0;
      double drain = 0.0;
      PotionHue057? inHue;
      double inUnits = 0.0;

      final pSrc = ctrl.isAnimatingPour && ctrl.pourDonorIndex == idx;
      final pDst = ctrl.isAnimatingPour && ctrl.pourReceiverIndex == idx;

      if (pSrc && ctrl.pourReceiverIndex != null) {
        final dstHome = slotOffset(ctrl.pourReceiverIndex!);
        final fromLeft = home.dx <= dstHome.dx;
        final hover = Offset(
          dstHome.dx + (fromLeft ? -28.0 : 28.0),
          dstHome.dy - 54.0,
        );
        pos = Offset.lerp(home, hover, flightBlend)!;
        tilt = (fromLeft ? 1.05 : -1.05) * flightBlend;
        drain = streamFrac * ctrl.pouringUnits;

        spoutPoint = Offset(
          dstHome.dx + itemW / 2,
          hover.dy + 34.0,
        );
        targetPoint = Offset(
          dstHome.dx + itemW / 2,
          dstHome.dy + 78.0,
        );
      } else if (pDst && ctrl.pouringHue != null) {
        inHue = ctrl.pouringHue;
        inUnits = streamFrac * ctrl.pouringUnits;
      }

      final picked = ctrl.pickedVialIndex == idx;
      final hSrc = ctrl.hintPair != null && ctrl.hintPair![0] == idx;
      final hDst = ctrl.hintPair != null && ctrl.hintPair![1] == idx;
      final rejected = ctrl.rejectedVialIndex == idx;

      children.add(
        Positioned(
          left: pos.dx,
          top: pos.dy,
          width: itemW,
          height: itemH,
          child: Center(
            child: CrystalBottleWidget057(
              vial: vial,
              index: idx,
              isPicked: picked,
              isHintDonor: hSrc,
              isHintReceiver: hDst,
              isPourDonor: pSrc,
              isPourReceiver: pDst,
              isRejected: rejected,
              tiltAngle: tilt,
              ripplePhase: _rippleCtrl.value,
              drainingUnits: drain,
              incomingHue: inHue,
              incomingUnits: inUnits,
              onTap: () => ctrl.handleVialTap(idx),
            ),
          ),
        ),
      );
    }

    if (streamVisible &&
        spoutPoint != null &&
        targetPoint != null &&
        ctrl.pouringHue != null) {
      children.add(
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: LivePourStreamPainter057(
                spoutPoint: spoutPoint,
                targetPoint: targetPoint,
                hue: ctrl.pouringHue!,
                phase: _rippleCtrl.value,
              ),
            ),
          ),
        ),
      );
    }

    return Stack(clipBehavior: Clip.none, children: children);
  }

  Widget _buildPillTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.55)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }

  Widget _buildBottomAction({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withOpacity(0.18),
                shape: BoxShape.circle,
                border: Border.all(color: color.withOpacity(0.55)),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Color(0xFFD1FAE5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageCompleteModal(ChromaGameController057 ctrl) {
    return Positioned.fill(
      child: Container(
        color: const Color(0xFF07130E).withOpacity(0.9),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _rippleCtrl,
                builder: (context, _) {
                  return CustomPaint(
                    painter: StarburstCelebrationPainter057(
                      phase: _rippleCtrl.value,
                    ),
                  );
                },
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1A4031), Color(0xFF0E241B)],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border:
                      Border.all(color: const Color(0xFF34D399), width: 2.0),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'LEVEL COMPLETED! FANTASTIC!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFF4A261),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Stage ${ctrl.activeStage}: ${ctrl.stageConfig.stageTitle}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFA7F3D0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (i) {
                        final on = i < ctrl.earnedStarsThisRun;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(
                            Icons.star_rounded,
                            size: 46,
                            color: on
                                ? const Color(0xFFF4A261)
                                : Colors.white24,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'Total Moves Used: ${ctrl.movesUsed == 0 ? ctrl.stageConfig.targetMoves : ctrl.movesUsed} • Target Moves: ${ctrl.stageConfig.targetMoves}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF6EE7B7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              setState(() => _previewVictory = false);
                              ctrl.restartStage();
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white38),
                              padding:
                                  const EdgeInsets.symmetric(vertical: 13),
                            ),
                            icon: const Icon(Icons.replay_rounded, size: 18),
                            label: const Text('REPLAY'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              setState(() => _previewVictory = false);
                              final nxt = (ctrl.activeStage <
                                      ChromaStageBuilder057.maxStages)
                                  ? ctrl.activeStage + 1
                                  : 1;
                              ctrl.startStage(nxt);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 13),
                            ),
                            icon: const Icon(Icons.skip_next_rounded, size: 20),
                            label: const Text(
                              'NEXT LEVEL',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== 3. LEVEL SELECTION GALLERY ====================

  Widget _buildStageGallery(ChromaGameController057 ctrl) {
    final stages = ChromaStageBuilder057.allStages();
    return Padding(
      key: const ValueKey('stages_057'),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSubHeader(
            title: 'CRYSTAL STAGE COLLECTION',
            subtitle:
                '${ctrl.clearedStages.length} Completed • ${ctrl.unlockedStage} Unlocked • 20 Total Stages',
          ),
          const SizedBox(height: 14),
          Expanded(
            child: GridView.builder(
              itemCount: stages.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 11,
                crossAxisSpacing: 11,
                childAspectRatio: 0.88,
              ),
              itemBuilder: (context, idx) {
                final cfg = stages[idx];
                final sNum = cfg.stageNumber;
                final done = ctrl.clearedStages.contains(sNum);
                final open = sNum <= ctrl.unlockedStage || done;
                final stars = ctrl.stageStars[sNum] ?? 0;
                final rec = ctrl.recordMoves[sNum];

                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: open
                      ? () {
                          ctrl.startStage(sNum);
                          _switchScreen(ChromaScreen057.play);
                        }
                      : null,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: done
                          ? const Color(0xFF10B981).withOpacity(0.22)
                          : open
                              ? const Color(0xFFF4A261).withOpacity(0.18)
                              : Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: done
                            ? const Color(0xFF34D399)
                            : open
                                ? const Color(0xFFF4A261)
                                : Colors.white12,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'S$sNum',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: open ? Colors.white : Colors.white38,
                              ),
                            ),
                            Icon(
                              done
                                  ? Icons.verified_rounded
                                  : open
                                      ? Icons.lock_open_rounded
                                      : Icons.lock_rounded,
                              size: 14,
                              color: done
                                  ? const Color(0xFF34D399)
                                  : open
                                      ? const Color(0xFFF4A261)
                                      : Colors.white30,
                            ),
                          ],
                        ),
                        Text(
                          '${cfg.hueCount} Hues',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: open
                                ? const Color(0xFFA7F3D0)
                                : Colors.white30,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(3, (s) {
                            return Icon(
                              Icons.star_rounded,
                              size: 13,
                              color: s < stars
                                  ? const Color(0xFFF4A261)
                                  : Colors.white24,
                            );
                          }),
                        ),
                        Text(
                          rec != null ? 'Best: $rec' : cfg.tierLabel,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==================== 4. ACHIEVEMENTS GALLERY ====================

  Widget _buildAchievementsGallery(ChromaGameController057 ctrl) {
    final list = ctrl.medals;
    return Padding(
      key: const ValueKey('medals_057'),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSubHeader(
            title: 'STUDIO ACHIEVEMENTS & MEDALS',
            subtitle:
                '${ctrl.clearedStages.length} Stages Cleared • ${ctrl.totalStars} Stars • ${ctrl.cumulativePours} Pours',
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final m = list[idx];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF153226).withOpacity(0.95),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: m.earned
                          ? const Color(0xFF34D399)
                          : Colors.white12,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: m.color.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(m.icon, color: m.color, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.title,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFD1FAE5),
                              ),
                            ),
                            Text(
                              m.detail,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFFA7F3D0),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: (m.earned
                                  ? const Color(0xFF34D399)
                                  : Colors.white)
                              .withOpacity(0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          m.earned ? 'EARNED' : m.statusText,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: m.earned
                                ? const Color(0xFF6EE7B7)
                                : Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==================== 5. HOW TO PLAY GUIDE ====================

  Widget _buildHowToPlayGuide(ChromaGameController057 ctrl) {
    const steps = [
      {
        'head': 'Step 1 — Lift & Fly an Apothecary Flask',
        'text':
            'Tap any crystal flask to lift it. Tap a destination flask to watch it fly across the bamboo shelf, tilt, and pour a continuous liquid stream.',
      },
      {
        'head': 'Step 2 — Valid Pouring Rules',
        'text':
            'You can only pour liquid into an empty flask or onto the exact same topmost color, as long as the destination flask has free capacity (4 layers max).',
      },
      {
        'head': 'Step 3 — Rose-Gold Blossom Stopper',
        'text':
            'When a flask holds 4 layers of a single pure hue, a Rose-Gold Blossom Stopper seals the neck automatically.',
      },
      {
        'head': 'Step 4 — Studio Assistance Tools',
        'text':
            'Use Undo to step backward, Hint for an AI-suggested move, Add Tube for an extra empty helper flask, or Restart to try a fresh strategy.',
      },
    ];

    return Padding(
      key: const ValueKey('guide_057'),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSubHeader(
            title: 'HOW TO PLAY CHROMAPOUR STUDIO',
            subtitle: 'Complete Rules & Puzzle Strategy Guide',
          ),
          const SizedBox(height: 14),
          Expanded(
            child: ListView.separated(
              itemCount: steps.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final s = steps[i];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF153226).withOpacity(0.95),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: const Color(0xFF34D399).withOpacity(0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s['head']!,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF6EE7B7),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s['text']!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: Color(0xFFD1FAE5),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==================== 6. SETTINGS PANEL ====================

  Widget _buildSettingsPanel(ChromaGameController057 ctrl) {
    return Padding(
      key: const ValueKey('settings_057'),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSubHeader(
            title: 'STUDIO AUDIO & HAPTIC SETTINGS',
            subtitle: 'Saved Automatically to Local Storage',
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF153226).withOpacity(0.95),
              borderRadius: BorderRadius.circular(22),
              border:
                  Border.all(color: const Color(0xFF34D399).withOpacity(0.45)),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  activeColor: const Color(0xFF34D399),
                  secondary: const Icon(Icons.library_music_rounded,
                      color: Color(0xFF6EE7B7)),
                  title: const Text(
                    'Background Music',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text(
                    'Ambient crystal melody during menu and puzzle play',
                  ),
                  value: ctrl.musicOn,
                  onChanged: ctrl.updateMusic,
                ),
                const Divider(color: Colors.white12),
                SwitchListTile(
                  activeColor: const Color(0xFFF4A261),
                  secondary: const Icon(Icons.graphic_eq_rounded,
                      color: Color(0xFFF4A261)),
                  title: const Text(
                    'Liquid & Button Sound Effects',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text(
                    'Water pouring stream, glass tap, error & victory chimes',
                  ),
                  value: ctrl.effectsOn,
                  onChanged: ctrl.updateEffects,
                ),
                const Divider(color: Colors.white12),
                SwitchListTile(
                  activeColor: const Color(0xFFFDE047),
                  secondary: const Icon(Icons.vibration_rounded,
                      color: Color(0xFFFDE047)),
                  title: const Text(
                    'Vibration Feedback',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text(
                    'Haptic pulse when selecting flasks or completing stages',
                  ),
                  value: ctrl.hapticsOn,
                  onChanged: ctrl.updateHaptics,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubHeader({required String title, required String subtitle}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF153226).withOpacity(0.95),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF34D399).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _switchScreen(ChromaScreen057.home),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Color(0xFF6EE7B7), size: 18),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFD1FAE5),
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                      fontSize: 11.5, color: Color(0xFFA7F3D0)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openPauseDialog(ChromaGameController057 ctrl) {
    ctrl.setPauseState(true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF153226),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFF34D399)),
        ),
        title: const Text(
          'PUZZLE PAUSED',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: Color(0xFF6EE7B7),
          ),
        ),
        content: const Text(
          'Your flask arrangement and move progress are saved automatically.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ctrl.setPauseState(false);
              _switchScreen(ChromaScreen057.home);
            },
            child: const Text('HOME MENU'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ctrl.restartStage();
            },
            child: const Text('RESTART'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ctrl.setPauseState(false);
            },
            child: const Text('RESUME'),
          ),
        ],
      ),
    );
  }

  void _promptExitDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF153226),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFE76F51)),
        ),
        title: const Text(
          'Exit ChromaPour Studio?',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'Your unlocked stages, stars, and current puzzle state are saved offline. Do you want to close the game?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE76F51),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              SystemNavigator.pop();
            },
            child: const Text('EXIT'),
          ),
        ],
      ),
    );
  }
}
