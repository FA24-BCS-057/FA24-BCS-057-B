import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_config.dart';
import '../models/votex_models.dart';
import '../motion/scroll_animations.dart';
import '../navigation/votex_transitions.dart';
import '../theme/votex_theme.dart';

/// Futuristic VOTEX Civic Crest Emblem (Electric Violet + Neon Cyan + Champagne Gold).
class VotexBrandMark extends StatelessWidget {
  final double size;
  final bool darkSurface;

  const VotexBrandMark({
    super.key,
    this.size = 44,
    this.darkSurface = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: RepaintBoundary(
        child: CustomPaint(painter: _VotexCrestPainter()),
      ),
    );
  }
}

class _VotexCrestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shield = Path()
      ..moveTo(w * 0.5, h * 0.04)
      ..lineTo(w * 0.92, h * 0.24)
      ..lineTo(w * 0.92, h * 0.72)
      ..lineTo(w * 0.5, h * 0.96)
      ..lineTo(w * 0.08, h * 0.72)
      ..lineTo(w * 0.08, h * 0.24)
      ..close();

    canvas.drawPath(
      shield,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF282E5E), Color(0xFF10182E)],
        ).createShader(Rect.fromLTWH(0, 0, w, h))
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
      shield,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            VotexColors.neonCyan,
            VotexColors.electricViolet,
            VotexColors.champagneGold,
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h))
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.052,
    );

    final check = Path()
      ..moveTo(w * 0.28, h * 0.43)
      ..lineTo(w * 0.47, h * 0.66)
      ..lineTo(w * 0.74, h * 0.32);

    canvas.drawPath(
      check,
      Paint()
        ..shader = VotexColors.royalCyanGradient
            .createShader(Rect.fromLTWH(0, 0, w, h))
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.115
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Interactive Gradient Primary CTA with hover lift & press spring.
class VotexGradientButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final LinearGradient gradient;

  const VotexGradientButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.loading = false,
    this.gradient = VotexColors.primaryCtaGradient,
  });

  @override
  State<VotexGradientButton> createState() => _VotexGradientButtonState();
}

class _VotexGradientButtonState extends State<VotexGradientButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null || widget.loading;
    final scale = disabled ? 1.0 : (_pressed ? 0.97 : (_hovered ? 1.02 : 1.0));

    return MouseRegion(
      cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown: disabled ? null : (_) => setState(() => _pressed = true),
        onTapUp: disabled ? null : (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: disabled ? null : widget.onPressed,
        child: AnimatedScale(
          scale: scale,
          duration: VotexMotion.fast,
          curve: VotexMotion.smooth,
          child: Opacity(
            opacity: disabled ? 0.45 : 1.0,
            child: AnimatedContainer(
              duration: VotexMotion.fast,
              decoration: BoxDecoration(
                gradient: widget.gradient,
                borderRadius: BorderRadius.circular(15),
                boxShadow: disabled
                    ? const []
                    : [
                        BoxShadow(
                          color: VotexColors.electricViolet
                              .withOpacity(_hovered ? 0.46 : 0.28),
                          blurRadius: _hovered ? 22 : 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.loading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: VotexColors.primaryText,
                      ),
                    )
                  else if (widget.icon != null)
                    Icon(widget.icon, size: 18, color: VotexColors.primaryText),
                  if (widget.loading || widget.icon != null)
                    const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      widget.label,
                      overflow: TextOverflow.ellipsis,
                      style: VotexTypography.sans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: VotexColors.primaryText,
                      ),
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

class VotexStatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final bool pulse;

  const VotexStatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.pulse = false,
  });

  factory VotexStatusBadge.fromStatus(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return const VotexStatusBadge(
          label: 'VOTING OPEN',
          color: VotexColors.neonCyan,
          pulse: true,
        );
      case 'approved':
        return const VotexStatusBadge(
          label: 'VERIFIED',
          color: VotexColors.emerald,
          icon: Icons.verified_rounded,
        );
      case 'finalized':
        return const VotexStatusBadge(
          label: 'RESULTS CERTIFIED',
          color: VotexColors.emerald,
          icon: Icons.emoji_events_rounded,
        );
      case 'pending':
        return const VotexStatusBadge(
          label: 'PENDING APPROVAL',
          color: VotexColors.champagneGold,
          icon: Icons.schedule_rounded,
        );
      case 'scheduled':
        return const VotexStatusBadge(
          label: 'UPCOMING',
          color: VotexColors.electricViolet,
          icon: Icons.event_outlined,
        );
      case 'runoff_pending':
        return const VotexStatusBadge(
          label: 'RUNOFF REQUIRED',
          color: VotexColors.richMagenta,
          icon: Icons.replay_rounded,
        );
      case 'closed_awaiting_tally':
        return const VotexStatusBadge(
          label: 'AWAITING CERTIFICATION',
          color: VotexColors.champagneGold,
          icon: Icons.verified_user_outlined,
        );
      case 'rejected':
      case 'suspended':
      case 'void_insufficient_turnout':
      case 'void_deadlock_tie':
        return VotexStatusBadge(
          label: status.toLowerCase().contains('void')
              ? 'DECLARED VOID'
              : status.toUpperCase(),
          color: VotexColors.danger,
          icon: Icons.gpp_bad_rounded,
        );
      default:
        return VotexStatusBadge(
          label: status.toUpperCase().replaceAll('_', ' '),
          color: VotexColors.electricViolet,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pulse) ...[
            VotexLivePulseDot(color: color, size: 7),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: VotexTypography.sans(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fintech-inspired KPI stat tile with animated numeric counter & top accent beam.
class VotexMetricTile extends StatefulWidget {
  final String label;
  final String value;
  final num? numericValue;
  final IconData icon;
  final Color accent;
  final String? subtitle;

  const VotexMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.numericValue,
    required this.icon,
    this.accent = VotexColors.electricViolet,
    this.subtitle,
  });

  @override
  State<VotexMetricTile> createState() => _VotexMetricTileState();
}

class _VotexMetricTileState extends State<VotexMetricTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: VotexMotion.fast,
        curve: VotexMotion.smooth,
        decoration: BoxDecoration(
          gradient: VotexColors.cardSheenGradient,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: _hovered
                ? widget.accent.withOpacity(0.55)
                : VotexColors.borderSubtle,
          ),
          boxShadow: [
            BoxShadow(
              color: _hovered
                  ? widget.accent.withOpacity(0.16)
                  : Colors.black.withOpacity(0.24),
              blurRadius: _hovered ? 22 : 12,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        widget.accent.withOpacity(0.24),
                        widget.accent.withOpacity(0.08),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: widget.accent.withOpacity(0.35)),
                  ),
                  child: Icon(widget.icon, size: 17, color: widget.accent),
                ),
                const Spacer(),
                Container(
                  width: 20,
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: widget.accent.withOpacity(0.75),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: widget.numericValue != null
                        ? VotexAnimatedCounter(
                            value: widget.numericValue!,
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(fontSize: 22, height: 1.15),
                          )
                        : Text(
                            widget.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(fontSize: 22, height: 1.15),
                          ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontSize: 12, height: 1.2),
                  ),
                  if (widget.subtitle != null)
                    Text(
                      widget.subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VotexTypography.sans(
                        fontSize: 10.5,
                        height: 1.2,
                        color: widget.accent,
                        fontWeight: FontWeight.w600,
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

/// Premium Candidate Portrait Card (Large visual portrait medallion + party pill + hover glow).
class VotexCandidatePortraitCard extends StatelessWidget {
  final CandidateModel candidate;
  final bool selected;
  final bool showSelector;
  final VoidCallback? onTap;
  final int colorIndex;

  const VotexCandidatePortraitCard({
    super.key,
    required this.candidate,
    this.selected = false,
    this.showSelector = false,
    this.onTap,
    this.colorIndex = 0,
  });

  LinearGradient get _avatarGradient => switch (colorIndex % 4) {
        0 => VotexColors.royalCyanGradient,
        1 => VotexColors.indigoVioletGradient,
        2 => VotexColors.violetMagentaGradient,
        _ => VotexColors.emeraldCyanGradient,
      };

  @override
  Widget build(BuildContext context) {
    final initials = candidate.fullName
        .split(' ')
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    return VotexPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: VotexMotion.fast,
        curve: VotexMotion.smooth,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    VotexColors.electricViolet.withOpacity(0.24),
                    VotexColors.deepIndigo,
                  ],
                )
              : VotexColors.cardSheenGradient,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? VotexColors.neonCyan : VotexColors.borderSubtle,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: VotexColors.neonCyan.withOpacity(0.20),
                    blurRadius: 22,
                    offset: const Offset(0, 6),
                  ),
                ]
              : const [],
        ),
        child: Row(
          children: [
            Hero(
              tag: 'cand-${candidate.id}',
              child: Container(
                width: 66,
                height: 66,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _avatarGradient,
                ),
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: VotexColors.midnightBlue,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initials.isEmpty ? 'C' : initials,
                    style: VotexTypography.display(
                      fontSize: 22,
                      color: VotexColors.primaryText,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          candidate.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: VotexColors.royalBlue.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      candidate.partyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VotexTypography.sans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: VotexColors.neonCyan,
                      ),
                    ),
                  ),
                  if (candidate.partySlogan.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '"${candidate.partySlogan}"',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(fontSize: 12.5, fontStyle: FontStyle.italic),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (showSelector)
              AnimatedScale(
                scale: selected ? 1.15 : 1.0,
                duration: VotexMotion.fast,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: selected ? VotexColors.royalCyanGradient : null,
                    border: selected
                        ? null
                        : Border.all(color: VotexColors.borderGlow, width: 1.5),
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded,
                          size: 18, color: VotexColors.deepObsidian)
                      : null,
                ),
              )
            else
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: VotexColors.elevatedSlate.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.arrow_forward_ios_rounded,
                    size: 14, color: VotexColors.neonCyan),
              ),
          ],
        ),
      ),
    );
  }
}

class VotexCountdownPill extends StatefulWidget {
  final DateTime targetTime;
  final String prefix;

  const VotexCountdownPill({
    super.key,
    required this.targetTime,
    this.prefix = 'Ends in',
  });

  @override
  State<VotexCountdownPill> createState() => _VotexCountdownPillState();
}

class _VotexCountdownPillState extends State<VotexCountdownPill> {
  late Timer _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = widget.targetTime.difference(DateTime.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remaining = widget.targetTime.difference(DateTime.now()));
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final closed = _remaining.isNegative;
    final days = _remaining.inDays;
    final hours = _remaining.inHours.remainder(24).toString().padLeft(2, '0');
    final mins = _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = _remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    final text = closed ? 'Voting Closed' : '${widget.prefix} ${days}d ${hours}h ${mins}m ${secs}s';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: VotexColors.deepIndigo.withOpacity(0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (closed ? VotexColors.danger : VotexColors.neonCyan).withOpacity(0.4),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.schedule_rounded,
            size: 14,
            color: closed ? VotexColors.danger : VotexColors.neonCyan,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: VotexTypography.display(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: closed ? VotexColors.danger : VotexColors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VotexSkeletonBox extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;

  const VotexSkeletonBox({
    super.key,
    required this.height,
    this.width,
    this.radius = 20,
  });

  @override
  State<VotexSkeletonBox> createState() => _VotexSkeletonBoxState();
}

class _VotexSkeletonBoxState extends State<VotexSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) => Container(
        height: widget.height,
        width: widget.width ?? double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          border: Border.all(color: VotexColors.borderSubtle.withOpacity(0.5)),
          color: Color.lerp(
            VotexColors.darkNavy,
            VotexColors.deepIndigo,
            _controller.value,
          ),
        ),
      ),
    );
  }
}

class VotexEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const VotexEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                gradient: VotexColors.indigoVioletGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: VotexColors.electricViolet.withOpacity(0.28),
                    blurRadius: 24,
                  ),
                ],
              ),
              child: Icon(icon, size: 34, color: VotexColors.primaryText),
            ),
            const SizedBox(height: 18),
            Text(title,
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(subtitle,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 22),
              VotexGradientButton(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

class VotexNavItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int badgeCount;
  final String group;

  const VotexNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badgeCount = 0,
    this.group = 'WORKSPACE',
  });
}

/// NEXT-GENERATION THREE-PLATFORM ADAPTIVE SHELL:
/// - Windows Desktop (>= 860px): Expandable/Collapsible Floating Glass Sidebar
///   with Grouped Sections, Illuminated Active Capsules, Hover Lift, Tooltips & Ctrl+1..5 Shortcuts.
/// - Android & iOS Mobile (< 860px): Custom Floating Obsidian Pill Dock with Expanding Active Indicator.
class VotexAdaptiveShell extends StatefulWidget {
  final String roleLabel;
  final Color roleAccent;
  final String userName;
  final String userSubtitle;
  final int selectedIndex;
  final List<VotexNavItem> items;
  final ValueChanged<int> onSelectIndex;
  final VoidCallback? onToggleTheme;
  final VoidCallback onLogout;
  final VoidCallback? onRefresh;
  final Widget body;
  final List<Widget>? topActions;

  const VotexAdaptiveShell({
    super.key,
    required this.roleLabel,
    required this.roleAccent,
    required this.userName,
    required this.userSubtitle,
    required this.selectedIndex,
    required this.items,
    required this.onSelectIndex,
    this.onToggleTheme,
    required this.onLogout,
    this.onRefresh,
    required this.body,
    this.topActions,
  });

  @override
  State<VotexAdaptiveShell> createState() => _VotexAdaptiveShellState();
}

class _VotexAdaptiveShellState extends State<VotexAdaptiveShell> {
  bool _collapsed = false;

  @override
  Widget build(BuildContext context) {
    final isDesktop = AppConfig.isDesktopLayout(context);

    final shortcutMap = <ShortcutActivator, VoidCallback>{
      for (int i = 0; i < widget.items.length && i < 6; i++)
        SingleActivator(
          LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i),
          control: true,
        ): () => widget.onSelectIndex(i),
      if (widget.onRefresh != null)
        const SingleActivator(LogicalKeyboardKey.keyR, control: true):
            widget.onRefresh!,
    };

    if (isDesktop) {
      final initials = widget.userName
          .split(' ')
          .where((s) => s.isNotEmpty)
          .take(2)
          .map((s) => s[0].toUpperCase())
          .join();

      // Group items cleanly by section header
      final groupedWidgets = <Widget>[];
      String? lastGroup;
      for (int idx = 0; idx < widget.items.length; idx++) {
        final item = widget.items[idx];
        if (item.group != lastGroup) {
          lastGroup = item.group;
          groupedWidgets.add(
            AnimatedSwitcher(
              duration: VotexMotion.fast,
              child: _collapsed
                  ? const Padding(
                      key: ValueKey('div'),
                      padding: EdgeInsets.symmetric(vertical: 8, horizontal: 14),
                      child: Divider(height: 1),
                    )
                  : Padding(
                      key: ValueKey('grp-${item.group}'),
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                      child: Text(
                        item.group,
                        style: VotexTypography.sans(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                          color: VotexColors.mutedText,
                        ),
                      ),
                    ),
            ),
          );
        }
        groupedWidgets.add(
          _DesktopSidebarNavItem(
            item: item,
            selected: idx == widget.selectedIndex,
            collapsed: _collapsed,
            shortcutLabel: 'Ctrl+${idx + 1}',
            onTap: () => widget.onSelectIndex(idx),
          ),
        );
      }

      return CallbackShortcuts(
        bindings: shortcutMap,
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: VotexColors.deepObsidian,
            body: VotexAmbientBackdrop(
              child: Row(
                children: [
                  // Floating Collapsible Glass-Obsidian Sidebar
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    width: _collapsed ? 88 : 284,
                    margin: const EdgeInsets.fromLTRB(14, 14, 0, 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF131B34), Color(0xFF0B1122)],
                      ),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: VotexColors.borderSubtle),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.42),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Brand + Collapse Toggle Row
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            _collapsed ? 14 : 18,
                            18,
                            _collapsed ? 14 : 14,
                            10,
                          ),
                          child: Row(
                            mainAxisAlignment: _collapsed
                                ? MainAxisAlignment.center
                                : MainAxisAlignment.start,
                            children: [
                              const VotexBrandMark(size: 38),
                              if (!_collapsed) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'VOTEX',
                                        style: VotexTypography.display(
                                          fontSize: 19,
                                          letterSpacing: 1.8,
                                        ),
                                      ),
                                      Text(
                                        'Digital Democracy',
                                        style: VotexTypography.sans(
                                          fontSize: 11,
                                          color: VotexColors.champagneGold,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Tooltip(
                                  message: 'Collapse Sidebar',
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => setState(() => _collapsed = true),
                                    child: Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: VotexColors.deepIndigo,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: VotexColors.borderSubtle),
                                      ),
                                      child: const Icon(
                                        Icons.chevron_left_rounded,
                                        size: 18,
                                        color: VotexColors.secondaryText,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (_collapsed)
                          Center(
                            child: Tooltip(
                              message: 'Expand Sidebar',
                              child: IconButton(
                                onPressed: () => setState(() => _collapsed = false),
                                icon: const Icon(Icons.chevron_right_rounded,
                                    color: VotexColors.neonCyan, size: 20),
                              ),
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    widget.roleAccent.withOpacity(0.18),
                                    VotexColors.deepIndigo.withOpacity(0.6),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: widget.roleAccent.withOpacity(0.42)),
                              ),
                              child: Row(
                                children: [
                                  VotexLivePulseDot(color: widget.roleAccent, size: 7),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Text(
                                      widget.roleLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: VotexTypography.sans(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                        color: VotexColors.primaryText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        // Navigation List
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            children: groupedWidgets,
                          ),
                        ),
                        // Luxury Profile Capsule
                        Container(
                          margin: const EdgeInsets.all(12),
                          padding: EdgeInsets.all(_collapsed ? 10 : 14),
                          decoration: BoxDecoration(
                            color: VotexColors.deepIndigo.withOpacity(0.72),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: VotexColors.borderSubtle),
                          ),
                          child: _collapsed
                              ? Column(
                                  children: [
                                    Tooltip(
                                      message: widget.userName,
                                      child: Container(
                                        width: 38,
                                        height: 38,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: VotexColors.indigoVioletGradient,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          initials.isEmpty ? 'U' : initials,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Tooltip(
                                      message: 'Sign Out',
                                      child: IconButton(
                                        onPressed: widget.onLogout,
                                        icon: const Icon(Icons.logout_rounded,
                                            size: 18, color: VotexColors.danger),
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: VotexColors.royalCyanGradient,
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            initials.isEmpty ? 'U' : initials,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 14,
                                              color: VotexColors.deepObsidian,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                widget.userName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13,
                                                  color: VotexColors.primaryText,
                                                ),
                                              ),
                                              Text(
                                                widget.userSubtitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: VotexColors.secondaryText,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        if (widget.onRefresh != null)
                                          Tooltip(
                                            message: 'Refresh (Ctrl+R)',
                                            child: InkWell(
                                              borderRadius: BorderRadius.circular(10),
                                              onTap: widget.onRefresh,
                                              child: Container(
                                                padding: const EdgeInsets.all(7),
                                                decoration: BoxDecoration(
                                                  color: VotexColors.darkNavy,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: const Icon(
                                                  Icons.refresh_rounded,
                                                  size: 16,
                                                  color: VotexColors.neonCyan,
                                                ),
                                              ),
                                            ),
                                          ),
                                        const Spacer(),
                                        TextButton.icon(
                                          onPressed: widget.onLogout,
                                          icon: const Icon(Icons.logout_rounded,
                                              size: 15, color: VotexColors.danger),
                                          label: const Text(
                                            'Sign Out',
                                            style: TextStyle(
                                                color: VotexColors.danger,
                                                fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),

                  // Main Content Stage
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          height: 68,
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Row(
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.items[widget.selectedIndex].label,
                                    style: Theme.of(context).textTheme.titleLarge,
                                  ),
                                  const Text(
                                    'Secure Digital Democracy Platform',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: VotexColors.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              if (widget.topActions != null) ...widget.topActions!,
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: VotexColors.darkNavy,
                                  borderRadius: BorderRadius.circular(999),
                                  border:
                                      Border.all(color: VotexColors.borderSubtle),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    VotexLivePulseDot(
                                        color: VotexColors.emerald, size: 7),
                                    SizedBox(width: 8),
                                    Text(
                                      'System Online',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: VotexColors.emerald,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: VotexTabTransition(
                            index: widget.selectedIndex,
                            child: widget.body,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // MOBILE LAYOUT (Android & iOS) — Floating Obsidian Capsule Dock
    return Scaffold(
      backgroundColor: VotexColors.deepObsidian,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: VotexColors.deepObsidian.withOpacity(0.92),
        title: Row(
          children: [
            const VotexBrandMark(size: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.items[widget.selectedIndex].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    widget.roleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: widget.roleAccent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (widget.topActions != null) ...widget.topActions!,
          if (widget.onRefresh != null)
            IconButton(
              tooltip: 'Refresh',
              onPressed: widget.onRefresh,
              icon: const Icon(Icons.refresh_rounded, color: VotexColors.neonCyan),
            ),
        ],
      ),
      body: VotexAmbientBackdrop(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 78),
          child: VotexTabTransition(
            index: widget.selectedIndex,
            child: widget.body,
          ),
        ),
      ),
      bottomNavigationBar: _MobileFloatingDock(
        items: widget.items,
        selectedIndex: widget.selectedIndex,
        onSelect: widget.onSelectIndex,
      ),
    );
  }
}

class _DesktopSidebarNavItem extends StatefulWidget {
  final VotexNavItem item;
  final bool selected;
  final bool collapsed;
  final String shortcutLabel;
  final VoidCallback onTap;

  const _DesktopSidebarNavItem({
    required this.item,
    required this.selected,
    required this.collapsed,
    required this.shortcutLabel,
    required this.onTap,
  });

  @override
  State<_DesktopSidebarNavItem> createState() => _DesktopSidebarNavItemState();
}

class _DesktopSidebarNavItemState extends State<_DesktopSidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final content = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: VotexMotion.fast,
          curve: VotexMotion.smooth,
          margin: const EdgeInsets.only(bottom: 5),
          padding: EdgeInsets.symmetric(
            horizontal: widget.collapsed ? 0 : 12,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            gradient: widget.selected
                ? LinearGradient(
                    colors: [
                      VotexColors.electricViolet.withOpacity(0.32),
                      VotexColors.royalBlue.withOpacity(0.18),
                      VotexColors.neonCyan.withOpacity(0.10),
                    ],
                  )
                : (_hovered
                    ? LinearGradient(
                        colors: [
                          VotexColors.deepIndigo.withOpacity(0.85),
                          VotexColors.darkNavy.withOpacity(0.5),
                        ],
                      )
                    : null),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: widget.selected
                  ? VotexColors.electricViolet.withOpacity(0.65)
                  : (_hovered
                      ? VotexColors.borderGlow.withOpacity(0.65)
                      : Colors.transparent),
            ),
          ),
          child: widget.collapsed
              ? Center(
                  child: Badge(
                    isLabelVisible: widget.item.badgeCount > 0,
                    backgroundColor: VotexColors.neonCyan,
                    textColor: VotexColors.deepObsidian,
                    label: Text('${widget.item.badgeCount}'),
                    child: Icon(
                      widget.selected ? widget.item.activeIcon : widget.item.icon,
                      size: 21,
                      color: widget.selected
                          ? VotexColors.neonCyan
                          : (_hovered
                              ? VotexColors.primaryText
                              : VotexColors.secondaryText),
                    ),
                  ),
                )
              : Row(
                  children: [
                    AnimatedContainer(
                      duration: VotexMotion.fast,
                      width: widget.selected ? 3.5 : 0,
                      height: widget.selected ? 20 : 0,
                      margin: EdgeInsets.only(right: widget.selected ? 10 : 0),
                      decoration: BoxDecoration(
                        gradient: VotexColors.royalCyanGradient,
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: widget.selected
                            ? [
                                BoxShadow(
                                  color: VotexColors.neonCyan.withOpacity(0.6),
                                  blurRadius: 8,
                                ),
                              ]
                            : const [],
                      ),
                    ),
                    AnimatedScale(
                      scale: widget.selected || _hovered ? 1.1 : 1.0,
                      duration: VotexMotion.fast,
                      child: Icon(
                        widget.selected ? widget.item.activeIcon : widget.item.icon,
                        size: 19,
                        color: widget.selected
                            ? VotexColors.neonCyan
                            : (_hovered
                                ? VotexColors.primaryText
                                : VotexColors.secondaryText),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AnimatedPadding(
                        duration: VotexMotion.fast,
                        padding: EdgeInsets.only(left: _hovered && !widget.selected ? 3 : 0),
                        child: Text(
                          widget.item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: VotexTypography.sans(
                            fontSize: 13.5,
                            fontWeight: widget.selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: widget.selected || _hovered
                                ? VotexColors.primaryText
                                : VotexColors.secondaryText,
                          ),
                        ),
                      ),
                    ),
                    if (widget.item.badgeCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          gradient: VotexColors.royalCyanGradient,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${widget.item.badgeCount}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: VotexColors.deepObsidian,
                          ),
                        ),
                      )
                    else
                      Text(
                        widget.shortcutLabel,
                        style: VotexTypography.mono(
                          fontSize: 10,
                          color: VotexColors.mutedText,
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );

    return widget.collapsed
        ? Tooltip(message: widget.item.label, child: content)
        : content;
  }
}

/// Custom Floating Pill Dock for Android & iOS Mobile.
class _MobileFloatingDock extends StatelessWidget {
  final List<VotexNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _MobileFloatingDock({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 12),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xF0182242), Color(0xF50E152B)],
          ),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: VotexColors.borderGlow.withOpacity(0.65)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(items.length, (i) {
            final item = items[i];
            final selected = i == selectedIndex;
            final dense = items.length >= 6;
            return Flexible(
              flex: selected ? 2 : 1,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.symmetric(
                    horizontal: selected ? (dense ? 8 : 11) : (dense ? 5 : 8),
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    gradient: selected
                        ? LinearGradient(
                            colors: [
                              VotexColors.electricViolet.withOpacity(0.35),
                              VotexColors.neonCyan.withOpacity(0.18),
                            ],
                          )
                        : null,
                    borderRadius: BorderRadius.circular(18),
                    border: selected
                        ? Border.all(
                            color: VotexColors.neonCyan.withOpacity(0.45),
                          )
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Badge(
                        isLabelVisible: item.badgeCount > 0,
                        backgroundColor: VotexColors.neonCyan,
                        textColor: VotexColors.deepObsidian,
                        label: Text('${item.badgeCount}'),
                        child: Icon(
                          selected ? item.activeIcon : item.icon,
                          size: 20,
                          color: selected
                              ? VotexColors.neonCyan
                              : VotexColors.secondaryText,
                        ),
                      ),
                      if (selected) ...[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            softWrap: false,
                            style: VotexTypography.sans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: VotexColors.primaryText,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
