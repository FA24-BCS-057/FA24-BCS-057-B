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

/// Password recovery screen dispatching real `resetPasswordForEmail` requests
/// with clear confirmation feedback and error handling.
class RecoverPasswordView extends ConsumerStatefulWidget {
  const RecoverPasswordView({super.key});

  @override
  ConsumerState<RecoverPasswordView> createState() =>
      _RecoverPasswordViewState();
}

class _RecoverPasswordViewState extends ConsumerState<RecoverPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  String? _dispatchedEmail;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submitRecovery() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final targetEmail = _emailController.text.trim().toLowerCase();
    final outcome = await ref
        .read(identityControllerProvider.notifier)
        .requestPasswordRecovery(targetEmail);

    if (!mounted) return;

    if (outcome.success) {
      setState(() => _dispatchedEmail = targetEmail);
      KinetixToast.show(
        context,
        message: outcome.message ?? 'Password reset link sent.',
        tone: KinetixTone.success,
      );
    } else if (outcome.isNotConfigured) {
      await ConnectionConfigSheet.show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(identityControllerProvider);

    return KinetixSplitCanopyScaffold(
      showBackButton: true,
      canopyTopPadding: 14,
      canopyBottomPadding: 26,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: KinetixColors.navyElevated,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: KinetixColors.glacierCyan.withOpacity(0.45),
              ),
            ),
            child: const Icon(
              Icons.key_rounded,
              color: KinetixColors.glacierCyan,
              size: 24,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Recover Password',
            style: KinetixTypography.display(
              27,
              weight: FontWeight.w800,
              color: KinetixColors.pureWhite,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Enter the email linked to your identity and we will send a secure reset link.',
            style: KinetixTypography.body(
              13.5,
              color: KinetixColors.iceTint.withOpacity(0.82),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_dispatchedEmail != null) ...[
              KinetixInlineBanner(
                key: const Key('recover_confirmation_banner'),
                tone: KinetixTone.success,
                title: 'Recovery Link Dispatched',
                message:
                    'If an account exists for $_dispatchedEmail, a password '
                    'reset link has been sent to that inbox. Open the link on '
                    'this device to set a new passphrase.',
              ),
              const SizedBox(height: 18),
            ],
            if (state.errorMessage != null) ...[
              KinetixInlineBanner(
                message: state.errorMessage!,
                tone: KinetixTone.error,
              ),
              const SizedBox(height: 18),
            ],
            KinetixInputField(
              fieldKey: const Key('recover_email_field'),
              label: 'Registered Email Address',
              hint: 'samiya@comsats.edu.pk',
              controller: _emailController,
              prefixIcon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submitRecovery(),
              validator: CredentialValidator.validateEmail,
            ),
            const SizedBox(height: 22),
            KinetixActionButton(
              key: const Key('recover_submit_button'),
              label: _dispatchedEmail == null
                  ? 'Send Reset Link'
                  : 'Resend Reset Link',
              icon: Icons.send_rounded,
              isLoading: state.isBusy,
              onPressed: _submitRecovery,
            ),
            const SizedBox(height: 16),
            KinetixActionButton(
              label: 'Back to Sign In',
              variant: KinetixButtonVariant.outlined,
              onPressed: () {
                ref.read(identityControllerProvider.notifier).clearError();
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  Navigator.of(context)
                      .pushReplacementNamed(KinetixRoutes.signIn);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
