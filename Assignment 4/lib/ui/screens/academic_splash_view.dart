import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/academic_constants.dart';
import '../../core/theme/botanical_palette.dart';
import '../../state/registry_providers.dart';
import '../widgets/laurel_crest_painter.dart';

/// Screen 1: AcademicSplashView
/// Displays the animated SylvaAcad 057 Botanical Laurel Crest while booting
/// the local SQLite database and performing interrupted-sync crash recovery.
class AcademicSplashView extends ConsumerStatefulWidget {
  const AcademicSplashView({
    super.key,
    required this.onBootComplete,
    this.minimumDuration = const Duration(milliseconds: 1100),
  });

  final VoidCallback onBootComplete;
  final Duration minimumDuration;

  @override
  ConsumerState<AcademicSplashView> createState() => _AcademicSplashViewState();
}

class _AcademicSplashViewState extends ConsumerState<AcademicSplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _crestController;
  String _bootStatus = 'Initializing local SQLite ledger...';
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _crestController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runBootSequence();
    });
  }

  Future<void> _runBootSequence() async {
    final minDelay = Future<void>.delayed(widget.minimumDuration);
    final controller = ref.read(registryControllerProvider.notifier);

    try {
      await controller.bootstrap();
      if (mounted) {
        final recovered =
            ref.read(registryControllerProvider).recoveredSyncCount;
        setState(() {
          _bootStatus = recovered > 0
              ? 'Recovered $recovered interrupted sync record(s)'
              : 'Local SQLite ledger verified & ready';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _bootStatus = 'Boot warning: $e';
        });
      }
    }

    await minDelay;
    if (mounted && !_completed) {
      _completed = true;
      widget.onBootComplete();
    }
  }

  @override
  void dispose() {
    _crestController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: BotanicalPalette.pineDeep,
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              BotanicalPalette.pineDeep,
              BotanicalPalette.pinePrimary,
              Color(0xFF1A4732),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
            child: Column(
              children: [
                const Spacer(),
                AnimatedBuilder(
                  animation: _crestController,
                  builder: (context, _) {
                    final curve = CurvedAnimation(
                      parent: _crestController,
                      curve: Curves.easeOutCubic,
                    ).value;
                    return Transform.scale(
                      scale: 0.88 + (0.12 * curve),
                      child: SizedBox(
                        width: 172,
                        height: 172,
                        child: CustomPaint(
                          painter: LaurelCrestPainter(
                            progress: curve,
                            darkSurface: true,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 28),
                Text(
                  'BOTANICAL HERITAGE REGISTRAR',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: BotanicalPalette.champagneGold,
                    letterSpacing: 2.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AcademicConstants.appName,
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Offline-First Student Registry • Local SQLite + Supabase Sync',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withOpacity(0.80),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: BotanicalPalette.champagneGold.withOpacity(0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: BotanicalPalette.champagneGold,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          _bootStatus,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withOpacity(0.92),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${AcademicConstants.studentRoll} • ${AcademicConstants.studentName}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: BotanicalPalette.champagneGold.withOpacity(0.85),
                    letterSpacing: 1.0,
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
