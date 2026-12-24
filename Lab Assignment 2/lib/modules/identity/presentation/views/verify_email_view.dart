import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/kinetix_router_app.dart';
import '../../../../core/components/kinetix_action_button.dart';
import '../../../../core/components/kinetix_constellation_painter.dart';
import '../../../../core/components/kinetix_toast.dart';
import '../../../../core/theme/kinetix_design_system.dart';
import '../state/identity_controller.dart';

/// Email verification confirmation view displaying the registered address in a
/// JetBrains Mono pill, 3-step checklist, live resend countdown timer, and
/// live status refresh CTA.
class VerifyEmailView extends ConsumerStatefulWidget {
  const VerifyEmailView({
    super.key,
    this.initialCooldownSeconds = 45,
  });

  final int initialCooldownSeconds;

  @override
  ConsumerState<VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends ConsumerState<VerifyEmailView> {
  Timer? _cooldownTimer;
  late int _secondsRemaining;
  String? _statusMessage;
  KinetixTone _statusTone = KinetixTone.info;

  @override
  void initState() {
    super.initState();
    _secondsRemaining = widget.initialCooldownSeconds;
    _startCooldown();
  }

  void _startCooldown([int? seconds]) {
    _cooldownTimer?.cancel();
    setState(() {
      _secondsRemaining = seconds ?? widget.initialCooldownSeconds;
    });
    if (_secondsRemaining <= 0) return;

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _resendEmail(String email) async {
    if (email.isEmpty || _secondsRemaining > 0) return;
    final outcome = await ref
        .read(identityControllerProvider.notifier)
        .resendVerificationEmail(email);

    if (!mounted) return;
    if (outcome.success) {
      _startCooldown(60);
      setState(() {
        _statusMessage = outcome.message ?? 'Verification link re-sent.';
        _statusTone = KinetixTone.success;
      });
      KinetixToast.show(
        context,
        message: _statusMessage!,
        tone: KinetixTone.success,
      );
    } else {
      setState(() {
        _statusMessage = outcome.message ?? 'Could not resend verification.';
        _statusTone = KinetixTone.error;
      });
    }
  }

  Future<void> _refreshStatus() async {
    final outcome = await ref
        .read(identityControllerProvider.notifier)
        .checkVerificationStatus();
    if (!mounted) return;

    if (outcome.success) {
      KinetixToast.show(
        context,
        message: outcome.message ?? 'Email verified!',
        tone: KinetixTone.success,
      );
      Navigator.of(context).pushNamedAndRemoveUntil(
        KinetixRoutes.home,
        (_) => false,
      );
    } else {
      setState(() {
        _statusMessage = outcome.message;
        _statusTone = KinetixTone.warning;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(identityControllerProvider);
    final email = state.pendingVerificationEmail ??
        state.unconfirmedEmailHint ??
        'your-email@domain.com';

    return KinetixSplitCanopyScaffold(
      showBackButton: true,
      onBack: () {
        Navigator.of(context).pushReplacementNamed(KinetixRoutes.signIn);
      },
      canopyTopPadding: 14,
      canopyBottomPadding: 26,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: KinetixColors.navyElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: KinetixColors.glacierCyan.withOpacity(0.45),
              ),
            ),
            child: const Icon(
              Icons.mark_email_read_outlined,
              color: KinetixColors.glacierCyan,
              size: 26,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Verify Your Inbox',
            style: KinetixTypography.display(
              27,
              weight: FontWeight.w800,
              color: KinetixColors.pureWhite,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'We dispatched a cryptographic confirmation link to activate your identity:',
            style: KinetixTypography.body(
              13.5,
              color: KinetixColors.iceTint.withOpacity(0.82),
            ),
          ),
          const SizedBox(height: 14),
          // Monospace email pill
          Container(
            key: const Key('verify_email_pill'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: KinetixColors.navyElevated.withOpacity(0.95),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: KinetixColors.glacierCyan.withOpacity(0.55),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified_outlined,
                  size: 16,
                  color: KinetixColors.glacierCyan,
                ),
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    email,
                    overflow: TextOverflow.ellipsis,
                    style: KinetixTypography.mono(
                      12.5,
                      weight: FontWeight.w600,
                      color: KinetixColors.pureWhite,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_statusMessage != null) ...[
            KinetixInlineBanner(
              message: _statusMessage!,
              tone: _statusTone,
            ),
            const SizedBox(height: 18),
          ],
          Text(
            'VERIFICATION PROTOCOL',
            style: KinetixTypography.label(
              11,
              weight: FontWeight.w700,
              color: KinetixColors.slateMuted,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          const _VerificationStepTile(
            index: '01',
            title: 'Open your email client',
            detail:
                'Locate the Supabase / KinetixAuth 057 message in your inbox or spam folder.',
          ),
          const SizedBox(height: 10),
          const _VerificationStepTile(
            index: '02',
            title: 'Tap the confirmation link',
            detail:
                'Confirming proves ownership and unlocks your Digital Identity Passport.',
          ),
          const SizedBox(height: 10),
          const _VerificationStepTile(
            index: '03',
            title: 'Refresh status or Sign In',
            detail:
                'Return here to refresh verification status or sign in with your credentials.',
          ),
          const SizedBox(height: 24),
          KinetixActionButton(
            key: const Key('verify_refresh_button'),
            label: 'Verify & Refresh Status',
            icon: Icons.refresh_rounded,
            isLoading: state.isBusy,
            onPressed: _refreshStatus,
          ),
          const SizedBox(height: 12),
          KinetixActionButton(
            key: const Key('verify_resend_button'),
            label: _secondsRemaining > 0
                ? 'Resend Confirmation Email (${_secondsRemaining}s)'
                : 'Resend Confirmation Email',
            icon: Icons.forward_to_inbox_rounded,
            variant: KinetixButtonVariant.outlined,
            onPressed: (_secondsRemaining > 0 || state.isBusy)
                ? null
                : () => _resendEmail(email),
          ),
          const SizedBox(height: 18),
          Center(
            child: TextButton.icon(
              key: const Key('verify_back_to_signin_button'),
              onPressed: () {
                ref.read(identityControllerProvider.notifier).clearError();
                Navigator.of(context)
                    .pushReplacementNamed(KinetixRoutes.signIn);
              },
              icon: const Icon(
                Icons.login_rounded,
                size: 18,
                color: KinetixColors.cobaltElectric,
              ),
              label: Text(
                'Return to Sign In',
                style: KinetixTypography.body(
                  14,
                  weight: FontWeight.w700,
                  color: KinetixColors.cobaltElectric,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationStepTile extends StatelessWidget {
  const _VerificationStepTile({
    required this.index,
    required this.title,
    required this.detail,
  });

  final String index;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KinetixColors.alabasterIce,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KinetixColors.slateBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: KinetixColors.iceTint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              index,
              style: KinetixTypography.mono(
                11,
                weight: FontWeight.w700,
                color: KinetixColors.cobaltElectric,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: KinetixTypography.body(
                    14,
                    weight: FontWeight.w700,
                    color: KinetixColors.midnightNavy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: KinetixTypography.body(
                    12.5,
                    color: KinetixColors.slateMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
