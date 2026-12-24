import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/kinetix_router_app.dart';
import '../../../../core/components/arc_strength_dial.dart';
import '../../../../core/components/connection_config_sheet.dart';
import '../../../../core/components/kinetix_action_button.dart';
import '../../../../core/components/kinetix_constellation_painter.dart';
import '../../../../core/components/kinetix_input_field.dart';
import '../../../../core/components/kinetix_toast.dart';
import '../../../../core/theme/kinetix_design_system.dart';
import '../../../../core/validation/credential_validator.dart';
import '../state/identity_controller.dart';

/// Registration view featuring the Circular Arc Password Strength Gauge,
/// live requirement chips, Terms modal, and Supabase account provisioning.
class CreateAccountView extends ConsumerStatefulWidget {
  const CreateAccountView({super.key});

  @override
  ConsumerState<CreateAccountView> createState() => _CreateAccountViewState();
}

class _CreateAccountViewState extends ConsumerState<CreateAccountView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _acceptedTerms = false;
  bool _termsError = false;
  PasswordStrengthReport _strengthReport =
      CredentialValidator.evaluatePassword('');

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _onPasswordChanged(String value) {
    setState(() {
      _strengthReport = CredentialValidator.evaluatePassword(value);
    });
  }

  Future<void> _submitRegistration() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!_acceptedTerms) {
      setState(() => _termsError = true);
    }
    if (!formValid || !_acceptedTerms) return;

    FocusScope.of(context).unfocus();

    final outcome = await ref.read(identityControllerProvider.notifier).register(
          email: _emailController.text,
          password: _passwordController.text,
          fullName: _nameController.text,
        );

    if (!mounted) return;

    if (outcome.success) {
      if (outcome.requiresEmailVerification) {
        KinetixToast.show(
          context,
          message: outcome.message ?? 'Verification email dispatched.',
          tone: KinetixTone.info,
        );
        Navigator.of(context).pushReplacementNamed(KinetixRoutes.verifyEmail);
      } else {
        KinetixToast.show(
          context,
          message: outcome.message ?? 'Identity created successfully.',
          tone: KinetixTone.success,
        );
        Navigator.of(context).pushNamedAndRemoveUntil(
          KinetixRoutes.home,
          (_) => false,
        );
      }
    } else if (outcome.isNotConfigured) {
      await ConnectionConfigSheet.show(context);
    }
  }

  void _showTermsModal() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: KinetixColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: KinetixColors.slateBorder,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Terms of Service & Identity Privacy',
                    style: KinetixTypography.display(20, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'KINETIXAUTH 057  •  REVISION 2026.1',
                    style: KinetixTypography.mono(
                      11,
                      color: KinetixColors.cobaltElectric,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: [
                        _termsSection(
                          '1. Cryptographic Authentication',
                          'Your account credentials are authenticated directly via '
                              'Supabase Auth over HTTPS using PKCE. Plain-text passwords '
                              'are never stored on this device or logged by KinetixAuth 057.',
                        ),
                        _termsSection(
                          '2. Email Ownership Verification',
                          'To protect workspace integrity, newly registered email '
                              'addresses must be confirmed via the verification link '
                              'before full passport access is granted.',
                        ),
                        _termsSection(
                          '3. Row Level Security (RLS)',
                          'Your profile metadata stored in public.profiles is protected '
                              'by PostgreSQL Row Level Security policies restricting read '
                              'and write access exclusively to your authenticated UUID.',
                        ),
                        _termsSection(
                          '4. Session Hygiene',
                          'You may terminate your session at any time via the Identity '
                              'Hub or Account Profile screens, immediately revoking local '
                              'access tokens.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  KinetixActionButton(
                    label: 'Accept Terms & Continue',
                    onPressed: () {
                      setState(() {
                        _acceptedTerms = true;
                        _termsError = false;
                      });
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _termsSection(String heading, String copy) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: KinetixTypography.body(
              14.5,
              weight: FontWeight.w700,
              color: KinetixColors.midnightNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(copy, style: KinetixTypography.body(13.5)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(identityControllerProvider);

    return KinetixSplitCanopyScaffold(
      showBackButton: Navigator.of(context).canPop(),
      trailingAction: _CloudStatusBadge(
        isConfigured: state.isCloudConfigured,
        onTap: () => ConnectionConfigSheet.show(context),
      ),
      canopyTopPadding: 14,
      canopyBottomPadding: 24,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const KinetixPrismLogo(size: 36, glow: false),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: KinetixColors.navyElevated,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: KinetixColors.glacierCyan.withOpacity(0.4),
                  ),
                ),
                child: Text(
                  'NEW IDENTITY PROVISIONING',
                  style: KinetixTypography.mono(
                    10,
                    weight: FontWeight.w700,
                    color: KinetixColors.glacierCyan,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Create Account',
            style: KinetixTypography.display(
              28,
              weight: FontWeight.w800,
              color: KinetixColors.pureWhite,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Register your verified email to activate your KinetixAuth 057 Digital Passport.',
            style: KinetixTypography.body(
              13.5,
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
            if (state.errorMessage != null) ...[
              KinetixInlineBanner(
                message: state.errorMessage!,
                tone: KinetixTone.error,
                actionLabel: state.errorMessage!.toLowerCase().contains('exists')
                    ? 'Go to Sign In'
                    : null,
                onAction: state.errorMessage!.toLowerCase().contains('exists')
                    ? () {
                        ref
                            .read(identityControllerProvider.notifier)
                            .clearError();
                        Navigator.of(context)
                            .pushReplacementNamed(KinetixRoutes.signIn);
                      }
                    : null,
              ),
              const SizedBox(height: 18),
            ],
            KinetixInputField(
              fieldKey: const Key('register_name_field'),
              label: 'Full Name (Optional)',
              hint: 'Samiya Khan',
              controller: _nameController,
              prefixIcon: Icons.badge_outlined,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              validator: CredentialValidator.validateOptionalFullName,
            ),
            const SizedBox(height: 16),
            KinetixInputField(
              fieldKey: const Key('register_email_field'),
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
              fieldKey: const Key('register_password_field'),
              label: 'Password',
              hint: 'Create a strong passphrase',
              controller: _passwordController,
              prefixIcon: Icons.lock_outline_rounded,
              obscureText: true,
              enableVisibilityToggle: true,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: _onPasswordChanged,
              validator: CredentialValidator.validateRegistrationPassword,
            ),
            const SizedBox(height: 14),
            ArcStrengthDial(report: _strengthReport),
            const SizedBox(height: 16),
            KinetixInputField(
              fieldKey: const Key('register_confirm_password_field'),
              label: 'Confirm Password',
              hint: 'Re-enter your passphrase',
              controller: _confirmController,
              prefixIcon: Icons.verified_user_outlined,
              obscureText: true,
              enableVisibilityToggle: true,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submitRegistration(),
              validator: (val) => CredentialValidator.validateConfirmPassword(
                val,
                _passwordController.text,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: _termsError
                    ? KinetixColors.crimsonSoft.withOpacity(0.5)
                    : KinetixColors.alabasterIce,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _termsError
                      ? KinetixColors.crimsonError
                      : KinetixColors.slateBorder,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Checkbox(
                    key: const Key('register_terms_checkbox'),
                    value: _acceptedTerms,
                    onChanged: (value) {
                      setState(() {
                        _acceptedTerms = value ?? false;
                        if (_acceptedTerms) _termsError = false;
                      });
                    },
                  ),
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'I agree to the ',
                          style: KinetixTypography.body(13),
                        ),
                        GestureDetector(
                          onTap: _showTermsModal,
                          child: Text(
                            'Terms of Service & Privacy Policy',
                            style: KinetixTypography.body(
                              13,
                              weight: FontWeight.w700,
                              color: KinetixColors.cobaltElectric,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_termsError) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  'Please accept the Terms of Service to create your account.',
                  style: KinetixTypography.body(
                    12,
                    weight: FontWeight.w500,
                    color: KinetixColors.crimsonError,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 22),
            KinetixActionButton(
              key: const Key('register_submit_button'),
              label: 'Create Verified Identity',
              icon: Icons.shield_outlined,
              isLoading: state.isBusy,
              onPressed: _submitRegistration,
            ),
            const SizedBox(height: 20),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Already have an identity? ',
                    style: KinetixTypography.body(
                      13.5,
                      color: KinetixColors.slateMuted,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      ref
                          .read(identityControllerProvider.notifier)
                          .clearError();
                      Navigator.of(context)
                          .pushReplacementNamed(KinetixRoutes.signIn);
                    },
                    child: Text(
                      'Sign In',
                      style: KinetixTypography.body(
                        13.5,
                        weight: FontWeight.w700,
                        color: KinetixColors.cobaltElectric,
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

class _CloudStatusBadge extends StatelessWidget {
  const _CloudStatusBadge({
    required this.isConfigured,
    required this.onTap,
  });

  final bool isConfigured;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: KinetixColors.navyElevated.withOpacity(0.9),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: isConfigured
                ? KinetixColors.emeraldSuccess.withOpacity(0.55)
                : KinetixColors.amberWarning.withOpacity(0.65),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: isConfigured
                    ? KinetixColors.emeraldSuccess
                    : KinetixColors.amberWarning,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              isConfigured ? 'Cloud Live' : 'Cloud Config',
              style: KinetixTypography.mono(
                10.5,
                weight: FontWeight.w700,
                color: KinetixColors.pureWhite,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
