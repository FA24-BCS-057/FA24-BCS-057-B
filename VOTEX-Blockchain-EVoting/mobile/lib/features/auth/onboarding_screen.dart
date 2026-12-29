import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/navigation/votex_transitions.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/votex_theme.dart';
import '../../core/widgets/votex_widgets.dart';
import 'welcome_and_auth_screens.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _page = 0;

  static const _slides = [
    (
      icon: Icons.verified_user_rounded,
      accent: VotexColors.neonCyan,
      tag: 'ONE CITIZEN • ONE VERIFIED VOTE',
      title: 'Trusted Civic Identity,\nZero Duplicate Votes',
      body:
          'Verify your identity once through official citizen approval and receive your personal single-use voting pass for every active election round.',
    ),
    (
      icon: Icons.lock_rounded,
      accent: VotexColors.electricPurple,
      tag: 'COMPLETE BALLOT SECRECY',
      title: 'Your Choice Stays\nStrictly Private',
      body:
          'Every ballot is sealed the moment you cast it. Neither election administrators nor trustees can ever see which candidate you selected.',
    ),
    (
      icon: Icons.groups_3_rounded,
      accent: VotexColors.goldAccent,
      tag: 'INDEPENDENT TRUSTEE CERTIFICATION',
      title: 'Fair, Transparent\nOfficial Results',
      body:
          'Independent election trustees jointly certify every election tally before official results are published, with automatic runoff protection for ties.',
    ),
  ];

  Future<void> _finish() async {
    await ref.read(secureStorageProvider).setOnboardingCompleted();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(votexSlideFadeRoute(const WelcomeScreen()));
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VotexColors.bgPrimary,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Hero(tag: 'votex-brand-crest', child: VotexBrandMark(size: 38)),
                      const SizedBox(width: 10),
                      Text(
                        'VOTEX',
                        style: VotexTypography.display(fontSize: 20, letterSpacing: 1.6),
                      ),
                      const Spacer(),
                      TextButton(onPressed: _finish, child: const Text('Skip')),
                    ],
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemCount: _slides.length,
                      itemBuilder: (context, index) {
                        final s = _slides[index];
                        return Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 360),
                                width: 118,
                                height: 118,
                                decoration: BoxDecoration(
                                  color: s.accent.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(32),
                                  border: Border.all(
                                    color: s.accent.withOpacity(0.45),
                                    width: 1.6,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: s.accent.withOpacity(0.22),
                                      blurRadius: 28,
                                    ),
                                  ],
                                ),
                                child: Icon(s.icon, size: 54, color: s.accent),
                              ),
                              const SizedBox(height: 30),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: s.accent.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: s.accent.withOpacity(0.35)),
                                ),
                                child: Text(
                                  s.tag,
                                  style: VotexTypography.sans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: s.accent,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                s.title,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.displaySmall,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                s.body,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      color: VotexColors.secondaryText,
                                    ),
                              ),
                            ],
                          ),
                          ),
                        );
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _slides.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: _page == i ? 32 : 8,
                        decoration: BoxDecoration(
                          gradient: _page == i ? VotexColors.primaryCtaGradient : null,
                          color: _page == i ? null : VotexColors.borderSubtle,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    width: double.infinity,
                    child: VotexGradientButton(
                      label: _page == _slides.length - 1
                          ? 'Enter VOTEX Civic Portal'
                          : 'Continue',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: () {
                        if (_page < _slides.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutCubic,
                          );
                        } else {
                          _finish();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
