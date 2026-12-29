import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/votex_theme.dart';

/// Viewport-aware scroll-triggered reveal animation.
/// Automatically listens to the nearest ancestor [Scrollable] and reveals the child
/// with fade + slide-up + subtle scale the FIRST time it enters the viewport.
/// Never replays unnecessarily and respects reduced-motion accessibility settings.
class VotexScrollReveal extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset slideOffset;
  final double initialScale;

  const VotexScrollReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 520),
    this.slideOffset = const Offset(0, 26),
    this.initialScale = 0.97,
  });

  @override
  State<VotexScrollReveal> createState() => _VotexScrollRevealState();
}

class _VotexScrollRevealState extends State<VotexScrollReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _curve;
  ScrollPosition? _scrollPosition;
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    WidgetsBinding.instance.addPostFrameCallback((_) => _attachAndCheck());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_revealed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _attachAndCheck());
    }
  }

  void _attachAndCheck() {
    if (!mounted || _revealed) return;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduced) {
      _revealed = true;
      _controller.value = 1.0;
      return;
    }

    final scrollable = Scrollable.maybeOf(context);
    if (scrollable != null && _scrollPosition != scrollable.position) {
      _scrollPosition?.removeListener(_checkVisibility);
      _scrollPosition = scrollable.position;
      _scrollPosition!.addListener(_checkVisibility);
    }
    _checkVisibility();
  }

  void _checkVisibility() {
    if (!mounted || _revealed) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;

    final topLeft = box.localToGlobal(Offset.zero);
    final viewportHeight = MediaQuery.of(context).size.height;
    // Trigger smoothly as soon as element enters or approaches the viewport
    if (topLeft.dy.isFinite && topLeft.dy < viewportHeight * 1.05) {
      _revealed = true;
      _scrollPosition?.removeListener(_checkVisibility);
      if (widget.delay == Duration.zero) {
        _controller.forward();
      } else {
        Future.delayed(widget.delay, () {
          if (mounted) _controller.forward();
        });
      }
    }
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_checkVisibility);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final t = _curve.value;
          final dx = widget.slideOffset.dx * (1 - t);
          final dy = widget.slideOffset.dy * (1 - t);
          final scale = widget.initialScale + (1 - widget.initialScale) * t;
          return Opacity(
            opacity: _opacity.value,
            child: Transform.translate(
              offset: Offset(dx, dy),
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.center,
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Animated numeric counter that smoothly counts up when entering the viewport.
class VotexAnimatedCounter extends StatelessWidget {
  final num value;
  final String prefix;
  final String suffix;
  final int decimals;
  final TextStyle? style;

  const VotexAnimatedCounter({
    super.key,
    required this.value,
    this.prefix = '',
    this.suffix = '',
    this.decimals = 0,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutExpo,
      builder: (context, animatedVal, _) {
        final formatted = decimals > 0
            ? animatedVal.toStringAsFixed(decimals)
            : animatedVal.round().toString();
        return Text(
          '$prefix$formatted$suffix',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style ?? Theme.of(context).textTheme.headlineMedium,
        );
      },
    );
  }
}

/// Top-edge ultra-thin glowing Violet -> Cyan scroll progress indicator.
class VotexScrollProgressLine extends StatelessWidget {
  final ScrollController controller;

  const VotexScrollProgressLine({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        double progress = 0;
        if (controller.hasClients && controller.position.maxScrollExtent > 0) {
          progress = (controller.offset / controller.position.maxScrollExtent)
              .clamp(0.0, 1.0);
        }
        return SizedBox(
          height: 3,
          width: double.infinity,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: progress,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: VotexColors.primaryCtaGradient,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Subtle parallax-reactive obsidian ambient glow backdrop (isolated in RepaintBoundary).
class VotexAmbientBackdrop extends StatelessWidget {
  final Widget child;
  final ScrollController? scrollController;

  const VotexAmbientBackdrop({
    super.key,
    required this.child,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: scrollController ?? const AlwaysStoppedAnimation(0),
              builder: (_, __) {
                final offset = (scrollController != null && scrollController!.hasClients)
                    ? scrollController!.offset
                    : 0.0;
                final shift = (offset * 0.14).clamp(0.0, 140.0);
                return CustomPaint(
                  painter: _AmbientMeshPainter(parallaxShift: shift),
                );
              },
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _AmbientMeshPainter extends CustomPainter {
  final double parallaxShift;
  _AmbientMeshPainter({required this.parallaxShift});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = VotexColors.deepObsidian,
    );

    // Subtle Electric Violet upper-right ambient orb
    final orb1Center = Offset(size.width * 0.85, 80 - parallaxShift * 0.6);
    final orb1Radius = math.max(size.width * 0.42, 240.0);
    canvas.drawCircle(
      orb1Center,
      orb1Radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            VotexColors.electricViolet.withOpacity(0.11),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: orb1Center, radius: orb1Radius)),
    );

    // Subtle Neon Cyan mid-left ambient orb
    final orb2Center = Offset(size.width * 0.10, size.height * 0.55 - parallaxShift * 0.4);
    final orb2Radius = math.max(size.width * 0.36, 200.0);
    canvas.drawCircle(
      orb2Center,
      orb2Radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            VotexColors.neonCyan.withOpacity(0.08),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: orb2Center, radius: orb2Radius)),
    );
  }

  @override
  bool shouldRepaint(covariant _AmbientMeshPainter oldDelegate) =>
      (oldDelegate.parallaxShift - parallaxShift).abs() > 0.5;
}

/// Smooth section heading with animated accent bar and optional trailing widget.
class VotexSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Color accent;

  const VotexSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.accent = VotexColors.neonCyan,
  });

  @override
  Widget build(BuildContext context) {
    return VotexScrollReveal(
      slideOffset: const Offset(0, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: subtitle != null ? 32 : 20,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [accent, VotexColors.electricViolet],
              ),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontSize: 12.5),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
