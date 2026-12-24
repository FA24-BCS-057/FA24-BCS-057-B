import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prism_citadel_breaker_057/data/citadel_models.dart';
import 'package:prism_citadel_breaker_057/data/citadel_persistence.dart';
import 'package:prism_citadel_breaker_057/data/citadel_stages.dart';
import 'package:prism_citadel_breaker_057/engine/citadel_physics_controller.dart';
import 'package:prism_citadel_breaker_057/main.dart';
import 'package:prism_citadel_breaker_057/screens/citadel_arena_view.dart';
import 'package:prism_citadel_breaker_057/screens/citadel_guide_view.dart';
import 'package:prism_citadel_breaker_057/screens/citadel_home_view.dart';
import 'package:prism_citadel_breaker_057/screens/citadel_levels_view.dart';
import 'package:prism_citadel_breaker_057/screens/citadel_settings_view.dart';
import 'package:prism_citadel_breaker_057/screens/citadel_trophies_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PrismCitadel 3D 057 — Physics, Power-ups & Stage Engine', () {
    test('All 12 campaign chapters are uniquely structured and valid', () {
      expect(CitadelStages.allStages.length, 12);
      final titles = <String>{};
      for (int i = 1; i <= 12; i++) {
        final stage = CitadelStages.byNumber(i);
        expect(stage.stageNumber, i);
        expect(stage.cells, isNotEmpty);
        expect(stage.startingBalls, greaterThanOrEqualTo(5));
        expect(stage.starThresholds.length, 3);
        expect(titles.add(stage.title), isTrue);
      }
    });

    test('Circle-vs-AABB collision decrements HP, reflects sphere, scores & breaks tile',
        () {
      final controller = CitadelPhysicsController(stageNumber: 1, randomSeed: 7);
      controller.bricks
        ..clear()
        ..add(CitadelBrick(
          id: 100,
          col: 3,
          row: 5,
          hp: 2,
          maxHp: 2,
          kind: BrickKind.marbleBlock,
        ));
      controller.ballCount = 1;
      controller.launchX = controller.brickCenter(controller.bricks.first).dx;

      // Aim straight up at the brick
      controller.releaseAim(overrideAngle: -math.pi / 2);
      expect(controller.phase, ArenaPhase.volley);
      expect(controller.spheres.length, 1);

      // Step until collision occurs
      bool hitObserved = false;
      for (int i = 0; i < 60; i++) {
        controller.step(0.016);
        if (controller.score > 0) {
          hitObserved = true;
          break;
        }
      }

      expect(hitObserved, isTrue);
      expect(controller.bricks.first.hp, 1);
      expect(controller.spheres.first.vy, greaterThan(0)); // Reflected downward
      expect(controller.turnCombo, greaterThanOrEqualTo(1));

      // Complete turn and finish breaking the tile on second shot
      for (int i = 0; i < 120 && controller.phase == ArenaPhase.volley; i++) {
        controller.step(0.016);
      }
      expect(controller.phase, ArenaPhase.aiming);

      controller.releaseAim(overrideAngle: -math.pi / 2);
      for (int i = 0; i < 80 && controller.phase == ArenaPhase.volley; i++) {
        controller.step(0.016);
      }
      expect(controller.bricksShattered, 1);
      expect(controller.phase, ArenaPhase.stageCleared);
      expect(controller.earnedStars, greaterThanOrEqualTo(1));
    });

    test('Multi-ball +1 Jade Orb pickup permanently increases volley count', () {
      final controller = CitadelPhysicsController(stageNumber: 1, randomSeed: 9);
      controller.bricks
        ..clear()
        ..add(CitadelBrick(
          id: 201,
          col: 3,
          row: 6,
          hp: 1,
          maxHp: 1,
          kind: BrickKind.jadeOrb,
        ))
        ..add(CitadelBrick(
          id: 202,
          col: 0,
          row: 0,
          hp: 5,
          maxHp: 5,
          kind: BrickKind.marbleBlock,
        ));
      controller.ballCount = 4;
      controller.launchX = controller.brickCenter(controller.bricks.first).dx;

      controller.releaseAim(overrideAngle: -math.pi / 2);
      for (int i = 0; i < 60; i++) {
        controller.step(0.016);
      }

      expect(controller.ballCount, 5);
      expect(controller.bricks.where((b) => b.kind == BrickKind.jadeOrb), isEmpty);
    });

    test('Power-ups: Prism Row Beam, Prism Column Beam, Ruby 3x3 Blast & Solar 2x',
        () {
      final controller = CitadelPhysicsController(stageNumber: 1, randomSeed: 11);
      controller.bricks
        ..clear()
        ..add(CitadelBrick(
            id: 1, col: 3, row: 4, hp: 2, maxHp: 2, kind: BrickKind.prismRow))
        ..add(CitadelBrick(
            id: 2, col: 1, row: 4, hp: 5, maxHp: 5, kind: BrickKind.marbleBlock))
        ..add(CitadelBrick(
            id: 3, col: 5, row: 4, hp: 5, maxHp: 5, kind: BrickKind.marbleBlock))
        ..add(CitadelBrick(
            id: 4, col: 3, row: 2, hp: 4, maxHp: 4, kind: BrickKind.prismColumn))
        ..add(CitadelBrick(
            id: 5, col: 3, row: 1, hp: 6, maxHp: 6, kind: BrickKind.marbleBlock));

      // Activate Solar 2x Double Strike relic
      expect(controller.activateRelic(TacticalRelic.solarDoubleStrike), isTrue);
      expect(controller.solarStrikeActive, isTrue);
      expect(controller.activeDamage, 2);

      controller.ballCount = 1;
      controller.launchX = controller.brickCenter(controller.bricks.first).dx;
      controller.releaseAim(overrideAngle: -math.pi / 2);

      for (int i = 0; i < 60; i++) {
        controller.step(0.016);
        if (controller.beams.isNotEmpty) break;
      }

      // Row beam hit both row-4 neighbors for 2 damage (Solar 2x)
      expect(controller.beams.any((b) => b.isRow && b.index == 4), isTrue);
      final leftNeighbor = controller.bricks.firstWhere((b) => b.id == 2);
      final rightNeighbor = controller.bricks.firstWhere((b) => b.id == 3);
      expect(leftNeighbor.hp, 3);
      expect(rightNeighbor.hp, 3);

      // Test Ruby 3x3 Blast detonator
      final blastController =
          CitadelPhysicsController(stageNumber: 1, randomSeed: 13);
      blastController.bricks
        ..clear()
        ..add(CitadelBrick(
          id: 10,
          col: 3,
          row: 5,
          hp: 1,
          maxHp: 1,
          kind: BrickKind.rubyDetonator,
        ))
        ..add(CitadelBrick(
          id: 11,
          col: 2,
          row: 5,
          hp: 3,
          maxHp: 3,
          kind: BrickKind.marbleBlock,
        ))
        ..add(CitadelBrick(
          id: 12,
          col: 4,
          row: 4,
          hp: 3,
          maxHp: 3,
          kind: BrickKind.marbleBlock,
        ))
        ..add(CitadelBrick(
          id: 13,
          col: 0,
          row: 0,
          hp: 10,
          maxHp: 10,
          kind: BrickKind.marbleBlock,
        ));
      blastController.ballCount = 1;
      blastController.launchX =
          blastController.brickCenter(blastController.bricks.first).dx;
      blastController.releaseAim(overrideAngle: -math.pi / 2);

      for (int i = 0; i < 60; i++) {
        blastController.step(0.016);
      }

      // Both 3x3 neighbors should be shattered by the Ruby Blast
      expect(blastController.bricks.any((b) => b.id == 11), isFalse);
      expect(blastController.bricks.any((b) => b.id == 12), isFalse);
      // Distant tile (0,0) remains untouched
      expect(blastController.bricks.any((b) => b.id == 13), isTrue);
    });

    test('Wall-ricochet aim sightline reflects accurately off side wall', () {
      final controller = CitadelPhysicsController(stageNumber: 1, randomSeed: 5);
      controller.bricks.clear();
      controller.aimReflectionEnabled = true;
      controller.startAim(const Offset(660, 740));

      final sightline = controller.computeAimSightline();
      expect(sightline.length, 3); // Origin -> Right Wall -> Reflected Point
      expect(
        sightline[1].dx,
        closeTo(
          CitadelPhysicsController.boardWidth -
              CitadelPhysicsController.sphereRadius,
          1.0,
        ),
      );
      expect(sightline[2].dx, lessThan(sightline[1].dx));
    });

    test('Endless wave progression spawns new wave and triggers Game Over on breach',
        () {
      final controller = CitadelPhysicsController(
        endlessMode: true,
        randomSeed: 42,
      );
      expect(controller.isEndless, isTrue);
      expect(controller.wave, 3);

      // Simulate one quick volley + recall to advance wave
      controller.releaseAim(overrideAngle: -math.pi / 2);
      controller.step(0.05);
      controller.recallSpheres();
      for (int i = 0; i < 60 && controller.phase == ArenaPhase.volley; i++) {
        controller.step(0.03);
      }
      expect(controller.wave, 4);
      expect(controller.phase, ArenaPhase.aiming);

      // Place a tile at row 8 and advance one more turn -> breaches row 9 (Game Over)
      controller.bricks.add(CitadelBrick(
        id: 999,
        col: 0,
        row: CitadelPhysicsController.dangerRow - 1,
        hp: 50,
        maxHp: 50,
      ));
      controller.releaseAim(overrideAngle: -math.pi / 3);
      controller.step(0.04);
      controller.recallSpheres();
      for (int i = 0; i < 60 && controller.phase == ArenaPhase.volley; i++) {
        controller.step(0.03);
      }
      expect(controller.phase, ArenaPhase.citadelFallen);
    });

    test('Local storage persistence saves and reloads profile & trophies accurately',
        () async {
      final prefs = await SharedPreferences.getInstance();
      final persistence = CitadelPersistence(prefs: prefs);
      final notifier = CitadelProfileNotifier(persistence);
      await notifier.hydrate();

      await notifier.recordCampaignClear(
        stageNumber: 1,
        score: 5400,
        stars: 3,
        bricksShattered: 32,
        maxCombo: 14,
        relicsUsed: 3,
      );
      await notifier.toggleMusic(false);

      // Reload into a brand-new notifier from the same SharedPreferences store
      final reloadedNotifier = CitadelProfileNotifier(persistence);
      await reloadedNotifier.hydrate();

      expect(reloadedNotifier.state.unlockedStage, 2);
      expect(reloadedNotifier.state.stageStars[1], 3);
      expect(reloadedNotifier.state.highScore, 5400);
      expect(reloadedNotifier.state.musicEnabled, isFalse);
      expect(reloadedNotifier.state.unlockedTrophyIds,
          containsAll(['first_fracture', 'combo_artisan', 'relic_tactician', 'citadel_sovereign']));
    });
  });

  group('PrismCitadel 3D 057 — Widget & Navigation Tests', () {
    testWidgets('Home Screen renders branding, CTAs & stats', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: PrismCitadelApp(homeOverride: CitadelHomeView()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PRISM CITADEL'), findsOneWidget);
      expect(find.text('ENDLESS CITADEL'), findsOneWidget);
      expect(find.text('Chapters'), findsOneWidget);
      expect(find.text('Trophy Room'), findsOneWidget);
      expect(find.text('How to Play'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('Levels Screen renders 12 architectural chapters', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: PrismCitadelApp(homeOverride: CitadelLevelsView()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CITADEL CHAPTERS'), findsOneWidget);
      expect(find.text('Alabaster Gate'), findsOneWidget);
      expect(find.text('Sunburst Pyramid'), findsOneWidget);
    });

    testWidgets('Arena Screen renders HUD, board, relics & pause dialog',
        (tester) async {
      final controller = CitadelPhysicsController(stageNumber: 1, randomSeed: 3);
      await tester.pumpWidget(
        ProviderScope(
          child: PrismCitadelApp(
            homeOverride: CitadelArenaView(
              stageNumber: 1,
              controllerOverride: controller,
              enableTicker: false,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('SCORE'), findsOneWidget);
      expect(find.text('Solar 2×'), findsOneWidget);
      expect(find.text('+5 Surge'), findsOneWidget);
      expect(find.text('Tremor'), findsOneWidget);

      // Tap pause icon and verify Pause overlay appears
      await tester.tap(find.byIcon(Icons.pause_rounded));
      await tester.pump();
      expect(find.text('GAME PAUSED'), findsOneWidget);
      expect(find.text('RESUME'), findsOneWidget);
    });

    testWidgets('Settings, Guide & Trophy Room screens render cleanly',
        (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: PrismCitadelApp(homeOverride: CitadelSettingsView()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('SETTINGS & AUDIO'), findsOneWidget);
      expect(find.text('Wall-Ricochet Aim Reflection'), findsOneWidget);

      await tester.pumpWidget(
        const ProviderScope(
          child: PrismCitadelApp(homeOverride: CitadelGuideView()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('HOW TO PLAY'), findsOneWidget);
      expect(find.text('PRECISION AIM & VOLLEY'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ruby 3×3 Detonator'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ruby 3×3 Detonator'), findsOneWidget);

      await tester.pumpWidget(
        const ProviderScope(
          child: PrismCitadelApp(homeOverride: CitadelTrophiesView()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('TROPHY ROOM'), findsOneWidget);
      expect(find.text('First Fracture'), findsOneWidget);
    });
  });
}
