import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/botanical_palette.dart';
import '../../state/registry_providers.dart';
import '../widgets/laurel_crest_painter.dart';

/// Screen 2: RegistrarOnboardingView
/// Concise 3-slide visual tour introducing SylvaAcad 057's offline-first
/// SQLite architecture, automatic Supabase sync, and dual-view registry.
class RegistrarOnboardingView extends ConsumerStatefulWidget {
  const RegistrarOnboardingView({super.key});

  @override
  ConsumerState<RegistrarOnboardingView> createState() =>
      _RegistrarOnboardingViewState();
}

class _RegistrarOnboardingViewState
    extends ConsumerState<RegistrarOnboardingView> {
  final PageController _pageController = PageController();
  int _activeIndex = 0;

  static const _slides = [
    _OnboardingSlideData(
      eyebrow: 'OFFLINE-FIRST FOUNDATION',
      title: 'Zero-Loss Local SQLite Registry',
      body:
          'Enroll, edit, search, and archive student records with full Roll & Registration duplicate protection — even with zero internet access.',
      highlightTag: 'Instant Local Persistence',
      icon: Icons.storage_rounded,
      accentColor: BotanicalPalette.pinePrimary,
    ),
    _OnboardingSlideData(
      eyebrow: 'AUTONOMOUS CLOUD ENGINE',
      title: 'Automatic Supabase Synchronization',
      body:
          'When connectivity returns, pending enrollments, updates, and soft-delete tombstones sync automatically using idempotent UUID upserts and conflict protection.',
      highlightTag: 'Optimistic Version Merge',
      icon: Icons.cloud_sync_rounded,
      accentColor: BotanicalPalette.sageEmerald,
    ),
    _OnboardingSlideData(
      eyebrow: 'EXECUTIVE ADMINISTRATION',
      title: 'Dual-View Ledger & Audit Timeline',
      body:
          'Switch effortlessly between Registrar Profile Cards and Academic Ledger Tables while tracking every sync event in a transparent vertical audit timeline.',
      highlightTag: 'Cards + Ledger Table',
      icon: Icons.table_chart_outlined,
      accentColor: BotanicalPalette.champagneGold,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    await ref.read(registryControllerProvider.notifier).completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLast = _activeIndex == _slides.length - 1;

    return Scaffold(
      backgroundColor: BotanicalPalette.parchmentBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 38,
                    height: 38,
                    child: CustomPaint(
                      painter: const LaurelCrestPainter(
                        progress: 1.0,
                        darkSurface: false,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SylvaAcad 057',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: BotanicalPalette.pinePrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Registrar Console Tour',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    key: const Key('btn_skip_onboarding'),
                    onPressed: _finishOnboarding,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) {
                  setState(() => _activeIndex = index);
                },
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 34,
                          ),
                          decoration: BoxDecoration(
                            color: BotanicalPalette.cardSurface,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: BotanicalPalette.sageBorder,
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: BotanicalPalette.pinePrimary
                                    .withOpacity(0.06),
                                blurRadius: 24,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 112,
                                height: 112,
                                decoration: BoxDecoration(
                                  color: BotanicalPalette.sagePanel,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: BotanicalPalette.champagneGold
                                        .withOpacity(0.6),
                                    width: 1.8,
                                  ),
                                ),
                                child: index == 0
                                    ? const Padding(
                                        padding: EdgeInsets.all(14),
                                        child: CustomPaint(
                                          painter: LaurelCrestPainter(
                                            progress: 1.0,
                                            darkSurface: false,
                                          ),
                                        ),
                                      )
                                    : Icon(
                                        slide.icon,
                                        size: 48,
                                        color: slide.accentColor,
                                      ),
                              ),
                              const SizedBox(height: 24),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: BotanicalPalette.champagneSoft,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: BotanicalPalette.champagneGold
                                        .withOpacity(0.45),
                                  ),
                                ),
                                child: Text(
                                  slide.highlightTag,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: BotanicalPalette.pinePrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                slide.eyebrow,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: BotanicalPalette.sageEmerald,
                                  letterSpacing: 1.4,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                slide.title,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: BotanicalPalette.pinePrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                slide.body,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (i) {
                      final active = i == _activeIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? BotanicalPalette.pinePrimary
                              : BotanicalPalette.sageBorder,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('btn_onboarding_continue'),
                      onPressed: () {
                        if (isLast) {
                          _finishOnboarding();
                        } else {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      },
                      icon: Icon(
                        isLast
                            ? Icons.dashboard_rounded
                            : Icons.arrow_forward_rounded,
                      ),
                      label: Text(
                        isLast ? 'Continue to Dashboard' : 'Next Highlight',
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
  }
}

class _OnboardingSlideData {
  const _OnboardingSlideData({
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.highlightTag,
    required this.icon,
    required this.accentColor,
  });

  final String eyebrow;
  final String title;
  final String body;
  final String highlightTag;
  final IconData icon;
  final Color accentColor;
}
