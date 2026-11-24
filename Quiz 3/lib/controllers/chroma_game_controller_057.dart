import 'package:flutter/material.dart';
import '../models/chroma_vial_models_057.dart';
import '../services/chroma_prefs_audio_057.dart';
import '../services/chroma_stage_builder_057.dart';

class ChromaGameController057 extends ChangeNotifier {
  final ChromaStorageService057 _storage = ChromaStorageService057();
  final ChromaAudioController057 audio = ChromaAudioController057();

  int activeStage = 1;
  int unlockedStage = 3;
  Set<int> clearedStages = {1, 2};
  Map<int, int> recordMoves = {1: 5, 2: 8};
  Map<int, int> stageStars = {1: 3, 2: 3};

  List<CrystalVial057> vials = [];
  List<PourStep057> history = [];
  int movesUsed = 0;
  int? pickedVialIndex;
  int? rejectedVialIndex;
  List<int>? hintPair;
  bool isAnimatingPour = false;
  int? pourDonorIndex;
  int? pourReceiverIndex;
  PotionHue057? pouringHue;
  int pouringUnits = 0;

  bool isPaused = false;
  bool isStageComplete = false;
  int earnedStarsThisRun = 3;
  int helperVialsAdded = 0;

  bool musicOn = true;
  bool effectsOn = true;
  bool hapticsOn = true;
  int cumulativePours = 14;
  String guidanceMessage =
      'Tap a crystal bottle to lift the topmost colored liquid.';

  ChromaGameController057({int initialStage = 1, bool startCompleted = false}) {
    final cfg = ChromaStageBuilder057.buildStage(initialStage);
    activeStage = cfg.stageNumber;
    vials = cfg.startingVials.map((v) => v.cloneWith()).toList();
    isStageComplete = startCompleted;
    if (startCompleted) {
      movesUsed = cfg.targetMoves;
    }
    _initFromDisk(startCompleted: startCompleted);
  }

  StageConfig057 get stageConfig =>
      ChromaStageBuilder057.buildStage(activeStage);

  int get totalStars =>
      stageStars.values.fold(0, (prev, element) => prev + element);

  List<MilestoneMedal057> get medals {
    final cleared = clearedStages.length;
    final stars = totalStars;
    return [
      MilestoneMedal057(
        code: 'bloom_starter',
        title: 'Crystal Apprentice',
        detail: 'Complete your first ChromaPour Studio bottle puzzle.',
        icon: Icons.auto_awesome_rounded,
        color: const Color(0xFFF43F5E),
        earned: cleared >= 1,
        statusText: '${cleared.clamp(0, 1)} / 1 Stage',
      ),
      MilestoneMedal057(
        code: 'five_stages',
        title: 'Velvet Sommelier',
        detail: 'Solve 5 progressive color water sorting stages.',
        icon: Icons.local_bar_rounded,
        color: const Color(0xFF8B5CF6),
        earned: cleared >= 5,
        statusText: '${cleared.clamp(0, 5)} / 5 Stages',
      ),
      MilestoneMedal057(
        code: 'star_collector',
        title: 'Golden Crown Collector',
        detail: 'Accumulate 10 or more performance stars.',
        icon: Icons.stars_rounded,
        color: const Color(0xFFF59E0B),
        earned: stars >= 10,
        statusText: '${stars.clamp(0, 10)} / 10 Stars',
      ),
      MilestoneMedal057(
        code: 'pour_artist',
        title: 'Silk Stream Artisan',
        detail: 'Perform 25 smooth liquid transfers across bottles.',
        icon: Icons.water_drop_rounded,
        color: const Color(0xFF06B6D4),
        earned: cumulativePours >= 25,
        statusText: '${cumulativePours.clamp(0, 25)} / 25 Pours',
      ),
      MilestoneMedal057(
        code: 'ten_stages',
        title: 'Apothecary Curator',
        detail: 'Master 10 stages in ChromaPour Studio 057.',
        icon: Icons.workspace_premium_rounded,
        color: const Color(0xFF10B981),
        earned: cleared >= 10,
        statusText: '${cleared.clamp(0, 10)} / 10 Stages',
      ),
      MilestoneMedal057(
        code: 'grand_empress',
        title: 'Chroma Empress 057',
        detail: 'Complete all 20 stages in the crystal collection.',
        icon: Icons.emoji_events_rounded,
        color: const Color(0xFFEC4899),
        earned: cleared >= 20,
        statusText: '${cleared.clamp(0, 20)} / 20 Stages',
      ),
    ];
  }

  Future<void> _initFromDisk({bool startCompleted = false}) async {
    final saved = await _storage.restore();
    activeStage = saved.activeStage;
    unlockedStage = saved.unlockedStage;
    clearedStages = Set<int>.from(saved.clearedStages);
    recordMoves = Map<int, int>.from(saved.recordMoves);
    stageStars = Map<int, int>.from(saved.stageStars);
    musicOn = saved.musicOn;
    effectsOn = saved.effectsOn;
    hapticsOn = saved.hapticsOn;
    cumulativePours = saved.cumulativePours;

    audio.musicOn = musicOn;
    audio.effectsOn = effectsOn;
    audio.hapticsOn = hapticsOn;
    await audio.setMusic(musicOn);

    final cfg = ChromaStageBuilder057.buildStage(activeStage);
    if (saved.savedVials != null &&
        saved.savedVials!.length >= cfg.startingVials.length) {
      vials = saved.savedVials!;
      movesUsed = startCompleted ? cfg.targetMoves : saved.savedMoves;
    } else {
      vials = cfg.startingVials.map((v) => v.cloneWith()).toList();
      movesUsed = startCompleted ? cfg.targetMoves : 0;
    }
    isStageComplete = startCompleted;
    notifyListeners();
  }

  Future<void> _saveToDisk() async {
    await _storage.persist(
      activeStage: activeStage,
      unlockedStage: unlockedStage,
      clearedStages: clearedStages,
      recordMoves: recordMoves,
      stageStars: stageStars,
      vials: vials,
      moves: movesUsed,
      musicOn: musicOn,
      effectsOn: effectsOn,
      hapticsOn: hapticsOn,
      cumulativePours: cumulativePours,
    );
  }

  void startStage(int stageNumber) {
    audio.tapButton();
    final cfg = ChromaStageBuilder057.buildStage(stageNumber);
    activeStage = cfg.stageNumber;
    vials = cfg.startingVials.map((v) => v.cloneWith()).toList();
    history = [];
    movesUsed = 0;
    pickedVialIndex = null;
    rejectedVialIndex = null;
    hintPair = null;
    isAnimatingPour = false;
    pourDonorIndex = null;
    pourReceiverIndex = null;
    pouringHue = null;
    pouringUnits = 0;
    isPaused = false;
    isStageComplete = false;
    helperVialsAdded = 0;
    guidanceMessage =
        'Stage ${cfg.stageNumber}: ${cfg.stageTitle} (${cfg.tierLabel}) — Sort ${cfg.hueCount} hues!';
    notifyListeners();
    _saveToDisk();
  }

  void restartStage() {
    startStage(activeStage);
  }

  Future<void> handleVialTap(int index) async {
    if (isAnimatingPour || isPaused || isStageComplete) return;
    if (index < 0 || index >= vials.length) return;

    final tapped = vials[index];

    if (pickedVialIndex == null) {
      if (tapped.isEmpty) {
        audio.rejectInvalid();
        rejectedVialIndex = index;
        guidanceMessage = 'An empty bottle cannot be used as a pouring source.';
        notifyListeners();
        return;
      }
      if (tapped.isCompleteMonochrome) {
        audio.tapButton();
        guidanceMessage = 'This crystal bottle is already complete and corked!';
        notifyListeners();
        return;
      }
      audio.selectBottle();
      pickedVialIndex = index;
      rejectedVialIndex = null;
      hintPair = null;
      guidanceMessage =
          'Bottle #${index + 1} (${tapped.topHue?.displayName}) lifted. Tap target bottle.';
      notifyListeners();
      return;
    }

    final donorIdx = pickedVialIndex!;
    if (donorIdx == index) {
      audio.tapButton();
      pickedVialIndex = null;
      guidanceMessage = 'Bottle lowered. Tap any bottle to begin pouring.';
      notifyListeners();
      return;
    }

    final donor = vials[donorIdx];
    final receiver = tapped;

    if (!receiver.canAcceptFrom(donor)) {
      audio.rejectInvalid();
      pickedVialIndex = null;
      rejectedVialIndex = index;
      guidanceMessage = receiver.isFull
          ? 'Cannot pour: Target bottle is already full!'
          : 'Cannot pour: Top liquid colors must match!';
      notifyListeners();
      return;
    }

    final count = donor.transferableUnitsTo(receiver);
    final hue = donor.topHue!;

    audio.pourLiquid();
    isAnimatingPour = true;
    pourDonorIndex = donorIdx;
    pourReceiverIndex = index;
    pouringHue = hue;
    pouringUnits = count;
    pickedVialIndex = null;
    hintPair = null;
    rejectedVialIndex = null;
    guidanceMessage =
        'Pouring $count layer(s) of ${hue.displayName} into Bottle #${index + 1}...';
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 500));

    final updated = vials.map((v) => v.cloneWith()).toList();
    final donorList = List<PotionHue057>.from(updated[donorIdx].segments);
    final receiverList = List<PotionHue057>.from(updated[index].segments);

    for (int i = 0; i < count; i++) {
      if (donorList.isNotEmpty) {
        donorList.removeLast();
        receiverList.add(hue);
      }
    }

    updated[donorIdx] = updated[donorIdx].cloneWith(segments: donorList);
    updated[index] = updated[index].cloneWith(segments: receiverList);

    vials = updated;
    history = [
      ...history,
      PourStep057(
        sourceIndex: donorIdx,
        targetIndex: index,
        hue: hue,
        units: count,
      ),
    ];
    movesUsed += 1;
    cumulativePours += 1;
    isAnimatingPour = false;
    pourDonorIndex = null;
    pourReceiverIndex = null;
    pouringHue = null;
    pouringUnits = 0;

    if (_isAllSorted(vials)) {
      audio.celebrateVictory();
      final target = stageConfig.targetMoves;
      int stars = 3;
      if (movesUsed > target + 6 || helperVialsAdded > 0) stars = 2;
      if (movesUsed > target + 14) stars = 1;

      earnedStarsThisRun = stars;
      isStageComplete = true;
      clearedStages = {...clearedStages, activeStage};
      if (activeStage + 1 > unlockedStage &&
          activeStage < ChromaStageBuilder057.maxStages) {
        unlockedStage = activeStage + 1;
      }

      final prevRec = recordMoves[activeStage];
      if (prevRec == null || movesUsed < prevRec) {
        recordMoves[activeStage] = movesUsed;
      }
      final prevStars = stageStars[activeStage] ?? 0;
      if (stars > prevStars) {
        stageStars[activeStage] = stars;
      }

      guidanceMessage =
          'Level Completed! Stage $activeStage solved in $movesUsed moves!';
    } else {
      final corked = vials[index].isCompleteMonochrome;
      guidanceMessage = corked
          ? 'Bottle #${index + 1} completed with pure ${hue.displayName}!'
          : 'Poured ${hue.displayName} into Bottle #${index + 1}.';
    }

    notifyListeners();
    _saveToDisk();
  }

  bool _isAllSorted(List<CrystalVial057> list) {
    for (final v in list) {
      if (v.isEmpty) continue;
      if (!v.isCompleteMonochrome) return false;
    }
    return true;
  }

  void undoStep() {
    if (isAnimatingPour || history.isEmpty) {
      audio.rejectInvalid();
      guidanceMessage = 'Move history is empty — nothing to undo.';
      notifyListeners();
      return;
    }
    audio.tapButton();
    final step = history.removeLast();
    final updated = vials.map((v) => v.cloneWith()).toList();
    final src = List<PotionHue057>.from(updated[step.sourceIndex].segments);
    final dst = List<PotionHue057>.from(updated[step.targetIndex].segments);

    for (int i = 0; i < step.units; i++) {
      if (dst.isNotEmpty) {
        src.add(dst.removeLast());
      }
    }

    updated[step.sourceIndex] =
        updated[step.sourceIndex].cloneWith(segments: src);
    updated[step.targetIndex] =
        updated[step.targetIndex].cloneWith(segments: dst);

    vials = updated;
    movesUsed = (movesUsed - 1).clamp(0, 9999);
    pickedVialIndex = null;
    hintPair = null;
    rejectedVialIndex = null;
    guidanceMessage =
        'Reversed pour from Bottle #${step.sourceIndex + 1} → Bottle #${step.targetIndex + 1}.';
    notifyListeners();
    _saveToDisk();
  }

  void requestHint() {
    if (isAnimatingPour || isStageComplete) return;
    final suggestion = ChromaStageBuilder057.suggestOptimalPour(vials);
    if (suggestion == null) {
      audio.rejectInvalid();
      guidanceMessage =
          'No valid direct pours found — try Add Tube or Undo!';
      notifyListeners();
      return;
    }
    audio.selectBottle();
    hintPair = suggestion;
    pickedVialIndex = suggestion[0];
    guidanceMessage =
        'Hint: Pour Bottle #${suggestion[0] + 1} into Bottle #${suggestion[1] + 1}!';
    notifyListeners();
  }

  void addExtraEmptyVial() {
    if (isAnimatingPour || isStageComplete) return;
    if (helperVialsAdded >= 2) {
      audio.rejectInvalid();
      guidanceMessage = 'Maximum 2 extra helper bottles already on the table!';
      notifyListeners();
      return;
    }
    audio.selectBottle();
    vials = [
      ...vials,
      CrystalVial057(vialId: vials.length, segments: const []),
    ];
    helperVialsAdded += 1;
    pickedVialIndex = null;
    hintPair = null;
    guidanceMessage = 'Added an extra empty crystal bottle for assistance!';
    notifyListeners();
    _saveToDisk();
  }

  void setPauseState(bool paused) {
    audio.tapButton();
    isPaused = paused;
    notifyListeners();
  }

  void updateMusic(bool val) {
    musicOn = val;
    audio.setMusic(val);
    notifyListeners();
    _saveToDisk();
  }

  void updateEffects(bool val) {
    effectsOn = val;
    audio.effectsOn = val;
    audio.tapButton();
    notifyListeners();
    _saveToDisk();
  }

  void updateHaptics(bool val) {
    hapticsOn = val;
    audio.hapticsOn = val;
    audio.tapButton();
    notifyListeners();
    _saveToDisk();
  }
}
