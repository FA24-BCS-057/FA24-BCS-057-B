import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../core/citadel_audio_engine.dart';
import '../core/citadel_palette.dart';
import '../data/citadel_models.dart';
import '../data/citadel_stages.dart';

/// Core 60fps 2D Brick-Breaker Ball Shooting physics & gameplay engine
/// for PrismCitadel 3D 057.
class CitadelPhysicsController extends ChangeNotifier {
  CitadelPhysicsController({
    int? stageNumber,
    bool endlessMode = false,
    int? randomSeed,
    this.onRunFinished,
  })  : _rng = math.Random(randomSeed ?? 57024),
        isEndless = endlessMode {
    if (endlessMode) {
      startEndless();
    } else {
      startStage(stageNumber ?? 1);
    }
  }

  // Logical coordinate system (aspect 700 x 960)
  static const double boardWidth = 700.0;
  static const double boardHeight = 960.0;
  static const int cols = CitadelStages.boardColumns;
  static const int dangerRow = 9;
  static const double boardPadX = 16.0;
  static const double topMargin = 46.0;
  static const double cellWidth = (boardWidth - boardPadX * 2) / cols;
  static const double cellHeight = 76.0;
  static const double cellGap = 8.0;
  static const double launchY = 914.0;
  static const double sphereRadius = 11.5;
  static const double baseSphereSpeed = 1040.0;
  static const double launchInterval = 0.062;
  static const double minAimElevation = 0.22; // ~12.6 deg from horizontal

  final math.Random _rng;
  final void Function(CitadelRunOutcome outcome)? onRunFinished;

  bool isEndless;
  StageBlueprint? currentStage;
  int currentStageNumber = 1;
  int wave = 1;

  ArenaPhase phase = ArenaPhase.aiming;
  bool isPaused = false;
  bool isTurboSpeed = false;
  bool aimReflectionEnabled = true;

  // Score & career telemetry for this run
  int score = 0;
  int turnCombo = 0;
  int maxCombo = 0;
  int bricksShattered = 0;
  int relicsUsed = 0;
  int turnsTaken = 0;
  int earnedStars = 0;

  // Multi-ball state
  int ballCount = 5;
  int surgeBonusBalls = 0;
  int _ballsRemainingToLaunch = 0;
  double _launchCooldown = 0.0;
  double launchX = boardWidth / 2;
  double? nextLaunchX;

  // Aiming state
  bool isDraggingAim = false;
  double aimAngle = -math.pi / 2;
  double _launchVx = 0.0;
  double _launchVy = -baseSphereSpeed;

  // Tactical Relics
  bool solarStrikeActive = false;
  final Map<TacticalRelic, int> relicCharges = {
    TacticalRelic.solarDoubleStrike: 2,
    TacticalRelic.volleySurge: 2,
    TacticalRelic.earthTremor: 1,
  };

  // Entities & Visual FX
  final List<CitadelBrick> bricks = [];
  final List<CitadelSphere> spheres = [];
  final List<GemShardParticle> particles = [];
  final List<PrismBeamFx> beams = [];
  final List<FloatingCallout> callouts = [];

  int _nextEntityId = 1;
  bool _outcomeReported = false;
  double _elapsedVisualTime = 0.0;

  double get visualClock => _elapsedVisualTime;
  int get totalVolleyBalls => ballCount + surgeBonusBalls;
  int get activeDamage => solarStrikeActive ? 2 : 1;
  int get solidBricksRemaining => bricks.where((b) => !b.isPickup).length;

  Rect brickRect(CitadelBrick brick) {
    final left = boardPadX + brick.col * cellWidth + cellGap / 2;
    final top =
        topMargin + (brick.row - brick.dropOffset) * cellHeight + cellGap / 2;
    return Rect.fromLTWH(
      left,
      top,
      cellWidth - cellGap,
      cellHeight - cellGap,
    );
  }

  Offset brickCenter(CitadelBrick brick) => brickRect(brick).center;

  void startStage(int stageNumber) {
    isEndless = false;
    currentStageNumber =
        stageNumber.clamp(1, CitadelStages.totalCampaignStages);
    final blueprint = CitadelStages.byNumber(currentStageNumber);
    currentStage = blueprint;
    _resetCommon(startingBalls: blueprint.startingBalls);
    wave = 1;

    for (final spec in blueprint.cells) {
      bricks.add(CitadelBrick(
        id: _nextEntityId++,
        col: spec.col,
        row: spec.row,
        hp: spec.hp,
        maxHp: spec.hp,
        kind: spec.kind,
      ));
    }
    notifyListeners();
  }

  void startEndless() {
    isEndless = true;
    currentStage = null;
    _resetCommon(startingBalls: 6);
    wave = 1;

    // Seed initial 3 architectural waves so the board looks immediately rich
    for (int w = 1; w <= 3; w++) {
      for (final b in bricks) {
        b.row += 1;
      }
      final rowSpecs = CitadelStages.generateEndlessRow(wave: w, rng: _rng);
      for (final spec in rowSpecs) {
        bricks.add(CitadelBrick(
          id: _nextEntityId++,
          col: spec.col,
          row: 0,
          hp: spec.hp,
          maxHp: spec.hp,
          kind: spec.kind,
        ));
      }
      wave = w;
    }
    notifyListeners();
  }

  void restart() {
    if (isEndless) {
      startEndless();
    } else {
      startStage(currentStageNumber);
    }
  }

  void _resetCommon({required int startingBalls}) {
    phase = ArenaPhase.aiming;
    isPaused = false;
    isTurboSpeed = false;
    score = 0;
    turnCombo = 0;
    maxCombo = 0;
    bricksShattered = 0;
    relicsUsed = 0;
    turnsTaken = 0;
    earnedStars = 0;
    ballCount = startingBalls;
    surgeBonusBalls = 0;
    _ballsRemainingToLaunch = 0;
    _launchCooldown = 0.0;
    launchX = boardWidth / 2;
    nextLaunchX = null;
    isDraggingAim = false;
    aimAngle = -math.pi / 2;
    solarStrikeActive = false;
    _outcomeReported = false;
    relicCharges[TacticalRelic.solarDoubleStrike] = 2;
    relicCharges[TacticalRelic.volleySurge] = 2;
    relicCharges[TacticalRelic.earthTremor] = 1;
    bricks.clear();
    spheres.clear();
    particles.clear();
    beams.clear();
    callouts.clear();
  }

  void togglePause([bool? value]) {
    if (phase == ArenaPhase.stageCleared || phase == ArenaPhase.citadelFallen) {
      return;
    }
    isPaused = value ?? !isPaused;
    notifyListeners();
  }

  void toggleTurboSpeed() {
    isTurboSpeed = !isTurboSpeed;
    notifyListeners();
  }

  /// Begin dragging to aim from any point on the board.
  void startAim(Offset logicalPos) {
    if (phase != ArenaPhase.aiming || isPaused) return;
    isDraggingAim = true;
    updateAim(logicalPos);
  }

  /// Update aim direction toward [logicalPos] with safe elevation clamping.
  void updateAim(Offset logicalPos) {
    if (phase != ArenaPhase.aiming || isPaused) return;
    isDraggingAim = true;
    final dx = logicalPos.dx - launchX;
    final dy = logicalPos.dy - launchY;

    // If user drags downward like a slingshot, invert vector; otherwise aim directly at finger
    final targetDx = dy > 24 ? -dx : dx;
    final targetDy = dy > 24 ? -dy : (dy > -12 ? -12.0 : dy);

    var angle = math.atan2(targetDy, targetDx);
    angle = angle.clamp(-math.pi + minAimElevation, -minAimElevation);
    aimAngle = angle;
    notifyListeners();
  }

  void cancelAim() {
    if (!isDraggingAim) return;
    isDraggingAim = false;
    notifyListeners();
  }

  /// Launches the multi-ball volley at the current [aimAngle] (or optional explicit angle).
  void releaseAim({double? overrideAngle}) {
    if (phase != ArenaPhase.aiming || isPaused) return;
    if (overrideAngle != null) {
      aimAngle =
          overrideAngle.clamp(-math.pi + minAimElevation, -minAimElevation);
    }
    isDraggingAim = false;
    phase = ArenaPhase.volley;
    turnCombo = 0;
    turnsTaken++;
    nextLaunchX = null;

    _launchVx = math.cos(aimAngle) * baseSphereSpeed;
    _launchVy = math.sin(aimAngle) * baseSphereSpeed;
    _ballsRemainingToLaunch = totalVolleyBalls;
    _launchCooldown = 0.0;
    spheres.clear();

    // Immediately launch the first sphere for zero-latency responsiveness
    _spawnSingleSphere();
    CitadelAudioEngine.instance.playSfx(CitadelSfx.shoot);
    notifyListeners();
  }

  void _spawnSingleSphere() {
    if (_ballsRemainingToLaunch <= 0) return;
    _ballsRemainingToLaunch--;
    spheres.add(CitadelSphere(
      id: _nextEntityId++,
      x: launchX,
      y: launchY,
      vx: _launchVx,
      vy: _launchVy,
      trail: [Offset(launchX, launchY)],
    ));
    _launchCooldown = launchInterval;
  }

  /// Recalls all airborne spheres back to the launch pedestal immediately.
  void recallSpheres() {
    if (phase != ArenaPhase.volley || isPaused) return;
    _ballsRemainingToLaunch = 0;
    final targetX = nextLaunchX ?? launchX;
    nextLaunchX = targetX;
    for (final s in spheres) {
      s.returning = true;
      s.vx = 0;
      s.vy = 0;
    }
    notifyListeners();
  }

  /// Activates one of the 3 HUD Tactical Relics. Returns true if consumed.
  bool activateRelic(TacticalRelic relic) {
    if (isPaused ||
        phase == ArenaPhase.stageCleared ||
        phase == ArenaPhase.citadelFallen) {
      return false;
    }
    final remaining = relicCharges[relic] ?? 0;
    if (remaining <= 0) return false;

    switch (relic) {
      case TacticalRelic.solarDoubleStrike:
        if (solarStrikeActive) return false;
        relicCharges[relic] = remaining - 1;
        solarStrikeActive = true;
        relicsUsed++;
        _spawnCallout(
          launchX,
          launchY - 84,
          'SOLAR 2× STRIKE!',
          CitadelPalette.topazDark,
        );
        _spawnRingBurst(launchX, launchY, CitadelPalette.topazGold, 66);
        CitadelAudioEngine.instance.playSfx(CitadelSfx.powerup);
        notifyListeners();
        return true;

      case TacticalRelic.volleySurge:
        relicCharges[relic] = remaining - 1;
        surgeBonusBalls += 5;
        relicsUsed++;
        if (phase == ArenaPhase.volley) {
          _ballsRemainingToLaunch += 5;
        }
        _spawnCallout(
          launchX,
          launchY - 64,
          '+5 VOLLEY SURGE!',
          CitadelPalette.royalTeal,
        );
        _spawnRingBurst(launchX, launchY, CitadelPalette.royalTeal, 58);
        CitadelAudioEngine.instance.playSfx(CitadelSfx.powerup);
        notifyListeners();
        return true;

      case TacticalRelic.earthTremor:
        final solidBricks = bricks.where((b) => !b.isPickup).toList();
        if (solidBricks.isEmpty) return false;
        relicCharges[relic] = remaining - 1;
        relicsUsed++;
        final lowestRow =
            solidBricks.map((b) => b.row).reduce((a, b) => a > b ? a : b);
        final tremorDamage = math.max(10, (wave * 3 + 8) * activeDamage);

        beams.add(PrismBeamFx(
          isRow: true,
          index: lowestRow,
          color: CitadelPalette.topazGold,
          life: 0.42,
          maxLife: 0.42,
        ));
        _spawnCallout(
          boardWidth / 2,
          topMargin + lowestRow * cellHeight + cellHeight / 2,
          'EARTH TREMOR!',
          CitadelPalette.rubyDark,
        );

        final rowTargets =
            bricks.where((b) => !b.isPickup && b.row == lowestRow).toList();
        for (final target in rowTargets) {
          _applyDamageToBrick(target, tremorDamage, triggerSpecials: true);
        }
        CitadelAudioEngine.instance.playSfx(CitadelSfx.powerup);
        _checkCampaignVictory();
        notifyListeners();
        return true;
    }
  }

  /// Computes exact wall-ricochet sightline segments for the dotted brass guide.
  List<Offset> computeAimSightline({bool? includeReflection}) {
    final reflect = includeReflection ?? aimReflectionEnabled;
    final start = Offset(launchX, launchY);
    final dir = Offset(math.cos(aimAngle), math.sin(aimAngle));

    final firstHit = _raycast(start, dir, maxDistance: 1200.0);
    final points = <Offset>[start, firstHit.point];

    if (reflect && firstHit.hitSideWall) {
      final reflectedDir = Offset(-dir.dx, dir.dy);
      final secondHit = _raycast(
        firstHit.point + reflectedDir * 1.5,
        reflectedDir,
        maxDistance: 460.0,
      );
      points.add(secondHit.point);
    }

    return points;
  }

  ({Offset point, bool hitSideWall}) _raycast(
    Offset origin,
    Offset dir, {
    required double maxDistance,
  }) {
    double bestT = maxDistance;
    bool hitSideWall = false;

    const minX = sphereRadius;
    const maxX = boardWidth - sphereRadius;
    const minY = topMargin + sphereRadius;

    if (dir.dx < -1e-6) {
      final t = (minX - origin.dx) / dir.dx;
      if (t > 0 && t < bestT) {
        bestT = t;
        hitSideWall = true;
      }
    } else if (dir.dx > 1e-6) {
      final t = (maxX - origin.dx) / dir.dx;
      if (t > 0 && t < bestT) {
        bestT = t;
        hitSideWall = true;
      }
    }

    if (dir.dy < -1e-6) {
      final t = (minY - origin.dy) / dir.dy;
      if (t > 0 && t < bestT) {
        bestT = t;
        hitSideWall = false;
      }
    }

    // Intersect inflated brick AABBs
    for (final brick in bricks) {
      if (brick.isPickup) continue;
      final r = brickRect(brick).inflate(sphereRadius);
      final t = _rayIntersectsRect(origin, dir, r);
      if (t != null && t > 0 && t < bestT) {
        bestT = t;
        hitSideWall = false;
      }
    }

    return (
      point: Offset(origin.dx + dir.dx * bestT, origin.dy + dir.dy * bestT),
      hitSideWall: hitSideWall,
    );
  }

  double? _rayIntersectsRect(Offset origin, Offset dir, Rect rect) {
    double tmin = -double.infinity;
    double tmax = double.infinity;

    if (dir.dx.abs() < 1e-6) {
      if (origin.dx < rect.left || origin.dx > rect.right) return null;
    } else {
      final tx1 = (rect.left - origin.dx) / dir.dx;
      final tx2 = (rect.right - origin.dx) / dir.dx;
      tmin = math.max(tmin, math.min(tx1, tx2));
      tmax = math.min(tmax, math.max(tx1, tx2));
    }

    if (dir.dy.abs() < 1e-6) {
      if (origin.dy < rect.top || origin.dy > rect.bottom) return null;
    } else {
      final ty1 = (rect.top - origin.dy) / dir.dy;
      final ty2 = (rect.bottom - origin.dy) / dir.dy;
      tmin = math.max(tmin, math.min(ty1, ty2));
      tmax = math.min(tmax, math.max(ty1, ty2));
    }

    if (tmax < math.max(0.0, tmin)) return null;
    return tmin >= 0 ? tmin : tmax;
  }

  /// Advances simulation by [rawDt] seconds (called from Ticker at 60fps or unit tests).
  void step(double rawDt) {
    if (isPaused) return;
    final clampedDt = rawDt.clamp(0.0, 0.05);
    _elapsedVisualTime += clampedDt;

    // Smooth visual decay for brick flashes, drop offsets, particles, beams, callouts
    _updateVisualFx(clampedDt);

    if (phase != ArenaPhase.volley) {
      notifyListeners();
      return;
    }

    final simDt = clampedDt * (isTurboSpeed ? 2.0 : 1.0);

    // Staggered multi-ball stream launcher
    if (_ballsRemainingToLaunch > 0) {
      _launchCooldown -= simDt;
      while (_ballsRemainingToLaunch > 0 && _launchCooldown <= 0.0) {
        _spawnSingleSphere();
      }
    }

    // Sub-step physics to eliminate tunneling
    final maxStepMove = baseSphereSpeed * simDt;
    final subSteps = math.max(1, (maxStepMove / (sphereRadius * 0.65)).ceil());
    final subDt = simDt / subSteps;

    for (int s = 0; s < subSteps; s++) {
      if (phase != ArenaPhase.volley) break;
      _stepSpheres(subDt);
    }

    // Check if volley has completely finished
    if (phase == ArenaPhase.volley &&
        _ballsRemainingToLaunch == 0 &&
        spheres.every((s) => s.returned)) {
      _finishTurn();
    }

    notifyListeners();
  }

  void _stepSpheres(double dt) {
    final targetReturnX = nextLaunchX ?? launchX;

    for (final sphere in List<CitadelSphere>.from(spheres)) {
      if (phase != ArenaPhase.volley) break;
      if (sphere.returned) continue;

      if (sphere.returning) {
        final dx = targetReturnX - sphere.x;
        final dy = launchY - sphere.y;
        final dist = math.sqrt(dx * dx + dy * dy);
        final glide = 1750.0 * dt;
        if (dist <= glide || dist < 4.0) {
          sphere.x = targetReturnX;
          sphere.y = launchY;
          sphere.returned = true;
        } else {
          sphere.x += (dx / dist) * glide;
          sphere.y += (dy / dist) * glide;
        }
        continue;
      }

      sphere.x += sphere.vx * dt;
      sphere.y += sphere.vy * dt;

      // Record smooth prism trail
      if (sphere.trail.isEmpty ||
          (Offset(sphere.x, sphere.y) - sphere.trail.last).distanceSquared >
              36.0) {
        sphere.trail.add(Offset(sphere.x, sphere.y));
        if (sphere.trail.length > 9) {
          sphere.trail.removeAt(0);
        }
      }

      // Wall reflections
      if (sphere.x - sphereRadius < 0) {
        sphere.x = sphereRadius;
        sphere.vx = sphere.vx.abs();
        CitadelAudioEngine.instance.playSfx(CitadelSfx.bounce);
      } else if (sphere.x + sphereRadius > boardWidth) {
        sphere.x = boardWidth - sphereRadius;
        sphere.vx = -sphere.vx.abs();
        CitadelAudioEngine.instance.playSfx(CitadelSfx.bounce);
      }

      if (sphere.y - sphereRadius < topMargin) {
        sphere.y = topMargin + sphereRadius;
        sphere.vy = sphere.vy.abs();
        CitadelAudioEngine.instance.playSfx(CitadelSfx.bounce);
      }

      // Floor return detection
      if (sphere.y >= launchY && sphere.vy > 0) {
        sphere.y = launchY;
        final landedX = sphere.x.clamp(48.0, boardWidth - 48.0);
        if (nextLaunchX == null) {
          nextLaunchX = landedX;
          sphere.x = landedX;
          sphere.returning = true;
          sphere.returned = true;
        } else {
          sphere.returning = true;
        }
        continue;
      }

      // Check brick & pickup collisions
      _resolveBrickCollisions(sphere);

      // Anti-stall vertical velocity floor
      final speed = math.sqrt(sphere.vx * sphere.vx + sphere.vy * sphere.vy);
      if (speed > 1.0 && sphere.vy.abs() < speed * 0.14) {
        final signY = sphere.vy >= 0 ? 1.0 : -1.0;
        final signX = sphere.vx >= 0 ? 1.0 : -1.0;
        sphere.vy = signY * speed * 0.16;
        sphere.vx = signX * math.sqrt(math.max(1.0, speed * speed - sphere.vy * sphere.vy));
      }
    }
  }

  void _resolveBrickCollisions(CitadelSphere sphere) {
    // Snapshot list because pickups/explosions can remove bricks
    for (int i = bricks.length - 1; i >= 0; i--) {
      if (i >= bricks.length) continue;
      final brick = bricks[i];
      final rect = brickRect(brick);

      if (brick.isPickup) {
        final center = rect.center;
        final dx = sphere.x - center.dx;
        final dy = sphere.y - center.dy;
        const pickupRadius = sphereRadius + cellWidth * 0.25;
        if (dx * dx + dy * dy <= pickupRadius * pickupRadius) {
          _collectJadeOrb(brick);
        }
        continue;
      }

      final closestX = sphere.x.clamp(rect.left, rect.right);
      final closestY = sphere.y.clamp(rect.top, rect.bottom);
      final dx = sphere.x - closestX;
      final dy = sphere.y - closestY;
      final distSq = dx * dx + dy * dy;

      if (distSq <= sphereRadius * sphereRadius) {
        // Compute accurate reflection normal
        if (dx.abs() < 1e-4 && dy.abs() < 1e-4) {
          // Center inside brick fallback: push out along shallowest axis
          final overlapLeft = (sphere.x - rect.left).abs();
          final overlapRight = (rect.right - sphere.x).abs();
          final overlapTop = (sphere.y - rect.top).abs();
          final overlapBottom = (rect.bottom - sphere.y).abs();
          final minH = math.min(overlapLeft, overlapRight);
          final minV = math.min(overlapTop, overlapBottom);
          if (minH < minV) {
            sphere.vx = overlapLeft < overlapRight
                ? -sphere.vx.abs()
                : sphere.vx.abs();
          } else {
            sphere.vy = overlapTop < overlapBottom
                ? -sphere.vy.abs()
                : sphere.vy.abs();
          }
        } else {
          final dist = math.sqrt(distSq);
          final nx = dx / dist;
          final ny = dy / dist;

          // Resolve penetration
          final penetration = sphereRadius - dist + 0.5;
          sphere.x += nx * penetration;
          sphere.y += ny * penetration;

          // Reflect along dominant axis for crisp architectural tile bounces
          if (nx.abs() > ny.abs()) {
            sphere.vx = nx > 0 ? sphere.vx.abs() : -sphere.vx.abs();
          } else {
            sphere.vy = ny > 0 ? sphere.vy.abs() : -sphere.vy.abs();
          }
        }

        _onSphereHitBrick(brick);
        // Handle one solid bounce per substep for deterministic stability
        break;
      }
    }
  }

  void _collectJadeOrb(CitadelBrick orb) {
    final center = brickCenter(orb);
    bricks.remove(orb);
    ballCount += 1;
    score += 75;
    _spawnRingBurst(center.dx, center.dy, CitadelPalette.botanicalJade, 46);
    _spawnGemShards(center.dx, center.dy, CitadelPalette.botanicalJade, 8);
    _spawnCallout(center.dx, center.dy - 10, '+1 SPHERE', CitadelPalette.jadeDark);
    CitadelAudioEngine.instance.playSfx(CitadelSfx.powerup);
  }

  void _onSphereHitBrick(CitadelBrick brick) {
    turnCombo += 1;
    if (turnCombo > maxCombo) maxCombo = turnCombo;

    final int hitScore = 10 + math.min<int>(turnCombo * 3, 90);
    score += hitScore;

    if (turnCombo > 0 && turnCombo % 5 == 0) {
      final center = brickCenter(brick);
      _spawnCallout(
        center.dx,
        center.dy - 24,
        'COMBO ×$turnCombo',
        CitadelPalette.topazDark,
      );
    }

    _applyDamageToBrick(brick, activeDamage, triggerSpecials: true);
    _checkCampaignVictory();
  }

  void _applyDamageToBrick(
    CitadelBrick brick,
    int damage, {
    required bool triggerSpecials,
  }) {
    if (!bricks.contains(brick) || brick.isPickup) return;

    final center = brickCenter(brick);
    brick.hp -= damage;
    brick.hitFlash = 1.0;

    // Trigger Row / Column Prism Beams on every direct strike!
    if (triggerSpecials && brick.kind == BrickKind.prismRow) {
      _triggerPrismRowBeam(brick.row, damage, sourceId: brick.id);
    } else if (triggerSpecials && brick.kind == BrickKind.prismColumn) {
      _triggerPrismColumnBeam(brick.col, damage, sourceId: brick.id);
    }

    if (brick.hp <= 0) {
      bricks.remove(brick);
      bricksShattered += 1;
      final breakBonus = 50 + brick.maxHp * 4;
      score += breakBonus;

      final gemColors = _colorForBrick(brick);
      _spawnGemShards(center.dx, center.dy, gemColors, 12);
      _spawnRingBurst(center.dx, center.dy, gemColors, 48);
      _spawnCallout(center.dx, center.dy, '+$breakBonus', gemColors);
      CitadelAudioEngine.instance.playSfx(CitadelSfx.breakGem);

      if (triggerSpecials && brick.kind == BrickKind.rubyDetonator) {
        _triggerRubyBlast(brick.col, brick.row, math.max(5, damage * 4));
      }
    } else {
      _spawnGemShards(center.dx, center.dy, _colorForBrick(brick), 3);
      CitadelAudioEngine.instance.playSfx(CitadelSfx.bounce);
    }
  }

  void _triggerPrismRowBeam(int row, int damage, {required int sourceId}) {
    beams.add(PrismBeamFx(
      isRow: true,
      index: row,
      color: CitadelPalette.botanicalJade,
      life: 0.34,
      maxLife: 0.34,
    ));
    CitadelAudioEngine.instance.playSfx(CitadelSfx.powerup);
    final targets = bricks
        .where((b) => !b.isPickup && b.row == row && b.id != sourceId)
        .toList();
    for (final target in targets) {
      _applyDamageToBrick(target, damage, triggerSpecials: false);
    }
  }

  void _triggerPrismColumnBeam(int col, int damage, {required int sourceId}) {
    beams.add(PrismBeamFx(
      isRow: false,
      index: col,
      color: CitadelPalette.royalAmethyst,
      life: 0.34,
      maxLife: 0.34,
    ));
    CitadelAudioEngine.instance.playSfx(CitadelSfx.powerup);
    final targets = bricks
        .where((b) => !b.isPickup && b.col == col && b.id != sourceId)
        .toList();
    for (final target in targets) {
      _applyDamageToBrick(target, damage, triggerSpecials: false);
    }
  }

  void _triggerRubyBlast(int centerCol, int centerRow, int blastDamage) {
    final centerX = boardPadX + (centerCol + 0.5) * cellWidth;
    final centerY = topMargin + (centerRow + 0.5) * cellHeight;
    _spawnRingBurst(centerX, centerY, CitadelPalette.coralRuby, 128);
    _spawnGemShards(centerX, centerY, CitadelPalette.coralRuby, 20);
    _spawnCallout(centerX, centerY - 18, 'RUBY BLAST!', CitadelPalette.rubyDark);
    CitadelAudioEngine.instance.playSfx(CitadelSfx.powerup);

    final neighbors = bricks
        .where((b) =>
            !b.isPickup &&
            (b.col - centerCol).abs() <= 1 &&
            (b.row - centerRow).abs() <= 1)
        .toList();
    for (final neighbor in neighbors) {
      _applyDamageToBrick(neighbor, blastDamage, triggerSpecials: true);
    }
  }

  void _checkCampaignVictory() {
    if (isEndless || phase == ArenaPhase.stageCleared) return;
    if (solidBricksRemaining == 0) {
      phase = ArenaPhase.stageCleared;
      _ballsRemainingToLaunch = 0;
      spheres.clear();

      // Efficiency turn bonus
      final efficiencyBonus = math.max(150, (14 - turnsTaken) * 85);
      score += efficiencyBonus;

      final thresholds = currentStage?.starThresholds ?? [600, 1200, 1800];
      if (score >= thresholds[2]) {
        earnedStars = 3;
      } else if (score >= thresholds[1]) {
        earnedStars = 2;
      } else {
        earnedStars = 1;
      }

      CitadelAudioEngine.instance.playSfx(CitadelSfx.victory);
      _reportOutcome(cleared: true);
    }
  }

  void _finishTurn() {
    launchX = (nextLaunchX ?? launchX).clamp(48.0, boardWidth - 48.0);
    nextLaunchX = null;
    spheres.clear();
    solarStrikeActive = false;
    surgeBonusBalls = 0;

    // Check campaign victory again
    if (!isEndless && solidBricksRemaining == 0) {
      _checkCampaignVictory();
      return;
    }

    // Advance all bricks down 1 row
    for (final brick in bricks) {
      brick.row += 1;
      brick.dropOffset = 1.0;
    }

    // Endless mode spawns a fresh escalating architectural wave at row 0
    if (isEndless) {
      wave += 1;
      final newRow = CitadelStages.generateEndlessRow(wave: wave, rng: _rng);
      for (final spec in newRow) {
        bricks.add(CitadelBrick(
          id: _nextEntityId++,
          col: spec.col,
          row: 0,
          hp: spec.hp,
          maxHp: spec.hp,
          kind: spec.kind,
          dropOffset: 0.75,
        ));
      }
      score += 50 + wave * 15;
    }

    // Remove uncollected pickups that reached the danger threshold
    bricks.removeWhere((b) => b.isPickup && b.row >= dangerRow);

    // Check if any solid brick breached the Citadel floor
    final breached = bricks.any((b) => !b.isPickup && b.row >= dangerRow);
    if (breached) {
      phase = ArenaPhase.citadelFallen;
      CitadelAudioEngine.instance.playSfx(CitadelSfx.gameover);
      _reportOutcome(cleared: false);
    } else {
      phase = ArenaPhase.aiming;
    }
  }

  void _reportOutcome({required bool cleared}) {
    if (_outcomeReported) return;
    _outcomeReported = true;
    onRunFinished?.call(CitadelRunOutcome(
      isEndless: isEndless,
      stageNumber: currentStageNumber,
      cleared: cleared,
      score: score,
      stars: earnedStars,
      waveReached: wave,
      bricksShattered: bricksShattered,
      maxCombo: maxCombo,
      relicsUsed: relicsUsed,
    ));
  }

  void _updateVisualFx(double dt) {
    for (final b in bricks) {
      if (b.hitFlash > 0) {
        b.hitFlash = math.max(0.0, b.hitFlash - dt * 5.2);
      }
      if (b.dropOffset > 0) {
        b.dropOffset = math.max(0.0, b.dropOffset - dt * 4.8);
      }
    }

    for (int i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        particles.removeAt(i);
        continue;
      }
      if (!p.isRing) {
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.vy += 420.0 * dt; // subtle gravity for tactile shards
        p.angle += p.vAngle * dt;
      }
    }

    for (int i = beams.length - 1; i >= 0; i--) {
      beams[i].life -= dt;
      if (beams[i].life <= 0) {
        beams.removeAt(i);
      }
    }

    for (int i = callouts.length - 1; i >= 0; i--) {
      final c = callouts[i];
      c.life -= dt;
      c.y -= 48.0 * dt;
      if (c.life <= 0) {
        callouts.removeAt(i);
      }
    }
  }

  Color _colorForBrick(CitadelBrick brick) {
    return switch (brick.kind) {
      BrickKind.prismRow => CitadelPalette.botanicalJade,
      BrickKind.prismColumn => CitadelPalette.royalAmethyst,
      BrickKind.rubyDetonator => CitadelPalette.coralRuby,
      BrickKind.jadeOrb => CitadelPalette.botanicalJade,
      BrickKind.armoredPillar => CitadelPalette.topazGold,
      BrickKind.marbleBlock => CitadelPalette.gemColorsForHp(brick.hp).face,
    };
  }

  void _spawnGemShards(double x, double y, Color color, int count) {
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * math.pi * 2;
      final speed = 90.0 + _rng.nextDouble() * 240.0;
      particles.add(GemShardParticle(
        x: x,
        y: y,
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed - 60.0,
        size: 5.5 + _rng.nextDouble() * 6.5,
        angle: _rng.nextDouble() * math.pi,
        vAngle: (_rng.nextDouble() - 0.5) * 11.0,
        color: color,
        life: 0.42 + _rng.nextDouble() * 0.25,
        maxLife: 0.67,
      ));
    }
  }

  void _spawnRingBurst(double x, double y, Color color, double maxRadius) {
    particles.add(GemShardParticle(
      x: x,
      y: y,
      vx: 0,
      vy: 0,
      size: maxRadius,
      angle: 0,
      vAngle: 0,
      color: color,
      life: 0.36,
      maxLife: 0.36,
      isRing: true,
    ));
  }

  void _spawnCallout(double x, double y, String text, Color color) {
    callouts.add(FloatingCallout(
      x: x.clamp(80.0, boardWidth - 80.0),
      y: y.clamp(70.0, boardHeight - 80.0),
      text: text,
      color: color,
      life: 0.85,
      maxLife: 0.85,
    ));
  }
}

class CitadelRunOutcome {
  const CitadelRunOutcome({
    required this.isEndless,
    required this.stageNumber,
    required this.cleared,
    required this.score,
    required this.stars,
    required this.waveReached,
    required this.bricksShattered,
    required this.maxCombo,
    required this.relicsUsed,
  });

  final bool isEndless;
  final int stageNumber;
  final bool cleared;
  final int score;
  final int stars;
  final int waveReached;
  final int bricksShattered;
  final int maxCombo;
  final int relicsUsed;
}
