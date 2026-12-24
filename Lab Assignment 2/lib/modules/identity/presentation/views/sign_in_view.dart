import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/kinetix_router_app.dart';
import '../../../../core/components/connection_config_sheet.dart';
import '../../../../core/components/kinetix_action_button.dart';
import '../../../../core/components/kinetix_constellation_painter.dart';
import '../../../../core/components/kinetix_input_field.dart';
import '../../../../core/components/kinetix_toast.dart';
import '../../../../core/theme/kinetix_design_system.dart';
import '../../../../core/validation/credential_validator.dart';
import '../state/identity_controller.dart';

/// Neo-Bank Sign In screen with Remember Session persistence, Forgot Password
/// routing, unconfirmed-email quick recovery, and Supabase Cloud Node config.
class SignInView extends ConsumerStatefulWidget {
  const SignInView({
    super.key,
    this.guardNotice,
  });

  /// Displayed when [ProtectedWorkspaceGate] blocks unauthorized access.
  final String? guardNotice;

  @override
  ConsumerState<SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends ConsumerState<SignInView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final initialEmail = ref.read(identityControllerProvider).rememberedEmail;
    _emailController = TextEditingController(text: initialEmail ?? '');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitSignIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final remember = ref.read(identityControllerProvider).rememberSession;
    final outcome = await ref.read(identityControllerProvider.notifier).signIn(
          email: _emailController.text,
          password: _passwordController.text,
          rememberSession: remember,
        );

    if (!mounted) return;

    if (outcome.success) {
      KinetixToast.show(
        context,
        message: outcome.message ?? 'Welcome back to KinetixAuth 057.',
        tone: KinetixTone.success,
      );
      Navigator.of(context).pushNamedAndRemoveUntil(
        KinetixRoutes.home,
        (_) => false,
      );
    } else if (outcome.isNotConfigured) {
      await ConnectionConfigSheet.show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(identityControllerProvider);

    return KinetixSplitCanopyScaffold(
      trailingAction: InkWell(
        key: const Key('signin_cloud_config_button'),
        onTap: () => ConnectionConfigSheet.show(context),
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: KinetixColors.navyElevated.withOpacity(0.92),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: state.isCloudConfigured
                  ? KinetixColors.emeraldSuccess.withOpacity(0.55)
                  : KinetixColors.amberWarning.withOpacity(0.65),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                state.isCloudConfigured
                    ? Icons.cloud_done_outlined
                    : Icons.settings_input_antenna_rounded,
                size: 14,
                color: state.isCloudConfigured
                    ? KinetixColors.emeraldSuccess
                    : KinetixColors.amberWarning,
              ),
              const SizedBox(width: 6),
              Text(
                state.isCloudConfigured ? 'Cloud Live' : 'Cloud Config',
                style: KinetixTypography.mono(
                  10.5,
                  weight: FontWeight.w700,
                  color: KinetixColors.pureWhite,
                ),
              ),
            ],
          ),
        ),
      ),
      canopyTopPadding: 18,
      canopyBottomPadding: 28,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const KinetixPrismLogo(size: 42, glow: false),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'KINETIXAUTH 057',
                    style: KinetixTypography.mono(
                      11,
                      weight: FontWeight.w700,
                      color: KinetixColors.glacierCyan,
                      letterSpacing: 1.4,
                    ),
                  ),
                  Text(
                    'Identity Access Gateway',
                    style: KinetixTypography.body(
                      12.5,
                      color: KinetixColors.iceTint.withOpacity(0.75),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Welcome Back',
            style: KinetixTypography.display(
              30,
              weight: FontWeight.w800,
              color: KinetixColors.pureWhite,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sign in with your verified credentials to unlock your Digital Passport.',
            style: KinetixTypography.body(
              14,
              color: KinetixColors.iceTint.withOpacity(0.8),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.guardNotice != null) ...[
              KinetixInlineBanner(
                key: const Key('route_guard_banner'),
                title: 'Protected Route Guard',
                message: widget.guardNotice!,
                tone: KinetixTone.warning,
              ),
              const SizedBox(height: 16),
            ],
            if (state.errorMessage != null) ...[
              KinetixInlineBanner(
                key: const Key('signin_error_banner'),
                message: state.errorMessage!,
                tone: KinetixTone.error,
                actionLabel: state.unconfirmedEmailHint != null
                    ? 'Open Email Verification'
                    : null,
                onAction: state.unconfirmedEmailHint != null
                    ? () {
                        ref
                            .read(identityControllerProvider.notifier)
                            .openPendingVerification(
                              state.unconfirmedEmailHint!,
                            );
                        Navigator.of(context)
                            .pushNamed(KinetixRoutes.verifyEmail);
                      }
                    : null,
              ),
              const SizedBox(height: 18),
            ],
            KinetixInputField(
              fieldKey: const Key('signin_email_field'),
              label: 'Email Address',
              hint: 'samiya@comsats.edu.pk',
              controller: _emailController,
              prefixIcon: Icons.alternate_email_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: CredentialValidator.validateEmail,
            ),
            const SizedBox(height: 16),
            KinetixInputField(
              fieldKey: const Key('signin_password_field'),
              label: 'Password',
              hint: 'Enter your passphrase',
              controller: _passwordController,
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: true,
              enableVisibilityToggle: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submitSignIn(),
              validator: CredentialValidator.validateLoginPassword,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                SizedBox(
                  height: 30,
                  child: Switch(
                    key: const Key('signin_remember_switch'),
                    value: state.rememberSession,
                    onChanged: (value) {
                      ref
                          .read(identityControllerProvider.notifier)
                          .setRememberSession(value);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Remember session',
                    style: KinetixTypography.body(
                      13.5,
                      weight: FontWeight.w600,
                      color: KinetixColors.slateBody,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('signin_forgot_password_button'),
                  onPressed: () {
                    ref.read(identityControllerProvider.notifier).clearError();
                    Navigator.of(context)
                        .pushNamed(KinetixRoutes.recoverPassword);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Forgot Password?',
                    style: KinetixTypography.body(
                      13.5,
                      weight: FontWeight.w700,
                      color: KinetixColors.cobaltElectric,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            KinetixActionButton(
              key: const Key('signin_submit_button'),
              label: 'Sign In Securely',
              icon: Icons.fingerprint_rounded,
              isLoading: state.isBusy,
              onPressed: _submitSignIn,
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'NEW TO KINETIXAUTH 057?',
                    style: KinetixTypography.mono(
                      10,
                      color: KinetixColors.slateMuted,
                    ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 16),
            KinetixActionButton(
              key: const Key('signin_go_register_button'),
              label: 'Create Verified Account',
              icon: Icons.person_add_alt_1_rounded,
              variant: KinetixButtonVariant.outlined,
              onPressed: () {
                ref.read(identityControllerProvider.notifier).clearError();
                Navigator.of(context).pushNamed(KinetixRoutes.register);
              },
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Node: ${state.cloudHostLabel}',
                style: KinetixTypography.mono(
                  11,
                  color: KinetixColors.slateMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
