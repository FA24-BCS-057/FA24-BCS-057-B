import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/kinetix_router_app.dart';
import '../../../../core/components/kinetix_action_button.dart';
import '../../../../core/components/kinetix_constellation_painter.dart';
import '../../../../core/components/kinetix_input_field.dart';
import '../../../../core/components/kinetix_toast.dart';
import '../../../../core/theme/kinetix_design_system.dart';
import '../../../../core/validation/credential_validator.dart';
import '../../../identity/domain/models/identity_account.dart';
import '../../../identity/presentation/state/identity_controller.dart';

/// Account Profile & Identity Metadata editor.
///
/// Can be displayed standalone on `/profile` or embedded inside the
/// drawer-free segmented switcher of `IdentityHomeView`.
class AccountProfileView extends ConsumerStatefulWidget {
  const AccountProfileView({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  ConsumerState<AccountProfileView> createState() => _AccountProfileViewState();
}

class _AccountProfileViewState extends ConsumerState<AccountProfileView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _departmentController;
  late final TextEditingController _bioController;
  String? _seededAccountId;

  @override
  void initState() {
    super.initState();
    final account = ref.read(identityControllerProvider).account;
    _seededAccountId = account?.id;
    _nameController = TextEditingController(text: account?.fullName ?? '');
    _departmentController =
        TextEditingController(text: account?.department ?? '');
    _bioController = TextEditingController(text: account?.bio ?? '');
  }

  void _syncControllersIfAccountChanged(IdentityAccount account) {
    if (_seededAccountId != account.id) {
      _seededAccountId = account.id;
      _nameController.text = account.fullName;
      _departmentController.text = account.department;
      _bioController.text = account.bio;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _departmentController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    final outcome =
        await ref.read(identityControllerProvider.notifier).updateProfile(
              fullName: _nameController.text,
              department: _departmentController.text,
              bio: _bioController.text,
            );

    if (!mounted) return;
    KinetixToast.show(
      context,
      message: outcome.message ??
          (outcome.success
              ? 'Profile synchronized.'
              : 'Failed to update profile.'),
      tone: outcome.success ? KinetixTone.success : KinetixTone.error,
    );
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Sign Out of KinetixAuth 057?',
          style: KinetixTypography.display(18, weight: FontWeight.w700),
        ),
        content: Text(
          'Your active Supabase session token on this device will be revoked '
          'immediately. You will need to sign in again to access your Digital '
          'Identity Passport.',
          style: KinetixTypography.body(14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: KinetixTypography.body(
                14,
                weight: FontWeight.w600,
                color: KinetixColors.slateMuted,
              ),
            ),
          ),
          ElevatedButton(
            key: const Key('confirm_logout_dialog_button'),
            style: ElevatedButton.styleFrom(
              backgroundColor: KinetixColors.crimsonError,
              foregroundColor: KinetixColors.pureWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final outcome = await ref.read(identityControllerProvider.notifier).signOut();
    if (!mounted) return;
    if (outcome.success) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        KinetixRoutes.signIn,
        (_) => false,
      );
    }
  }

  Future<void> _copyUuid(String uuid) async {
    await Clipboard.setData(ClipboardData(text: uuid));
    if (!mounted) return;
    KinetixToast.show(
      context,
      message: 'Supabase UUID copied to clipboard.',
      tone: KinetixTone.info,
    );
  }

  Widget _buildContent(
    BuildContext context,
    IdentityAccount account,
    IdentityState state,
  ) {
    final dateFmt = DateFormat('MMM d, yyyy • HH:mm');

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Identity summary strip
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: KinetixColors.pureWhite,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: KinetixColors.slateBorder),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        KinetixColors.midnightNavy,
                        KinetixColors.cobaltElectric,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    account.initials,
                    style: KinetixTypography.display(
                      20,
                      weight: FontWeight.w800,
                      color: KinetixColors.pureWhite,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.displayName,
                        style: KinetixTypography.display(
                          18,
                          weight: FontWeight.w700,
                          color: KinetixColors.midnightNavy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        account.email,
                        style: KinetixTypography.mono(
                          12,
                          color: KinetixColors.slateMuted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: account.emailVerified
                              ? KinetixColors.emeraldSoft
                              : KinetixColors.amberSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          account.emailVerified
                              ? 'EMAIL VERIFIED'
                              : 'VERIFICATION PENDING',
                          style: KinetixTypography.mono(
                            9.5,
                            weight: FontWeight.w700,
                            color: account.emailVerified
                                ? const Color(0xFF047857)
                                : const Color(0xFFB45309),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Text(
            'EDITABLE PROFILE CREDENTIALS',
            style: KinetixTypography.label(
              11,
              weight: FontWeight.w700,
              color: KinetixColors.slateMuted,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: KinetixColors.pureWhite,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: KinetixColors.slateBorder),
            ),
            child: Column(
              children: [
                KinetixInputField(
                  fieldKey: const Key('profile_fullname_field'),
                  label: 'Full Name',
                  hint: 'Samiya Khan',
                  controller: _nameController,
                  prefixIcon: Icons.person_outline_rounded,
                  validator: CredentialValidator.validateProfileFullName,
                ),
                const SizedBox(height: 14),
                KinetixInputField(
                  fieldKey: const Key('profile_department_field'),
                  label: 'Department / Organization',
                  hint: 'BS Computer Science • COMSATS',
                  controller: _departmentController,
                  prefixIcon: Icons.apartment_rounded,
                ),
                const SizedBox(height: 14),
                KinetixInputField(
                  fieldKey: const Key('profile_bio_field'),
                  label: 'Identity Bio',
                  hint: 'Mobile Engineering & Cloud Security',
                  controller: _bioController,
                  prefixIcon: Icons.notes_rounded,
                  maxLines: 3,
                ),
                const SizedBox(height: 18),
                KinetixActionButton(
                  key: const Key('profile_save_button'),
                  label: 'Sync Profile to Supabase',
                  icon: Icons.cloud_upload_outlined,
                  isLoading: state.isBusy,
                  onPressed: _saveProfile,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Text(
            'CRYPTOGRAPHIC ACCOUNT TELEMETRY',
            style: KinetixTypography.label(
              11,
              weight: FontWeight.w700,
              color: KinetixColors.slateMuted,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: KinetixColors.pureWhite,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: KinetixColors.slateBorder),
            ),
            child: Column(
              children: [
                _TelemetryRow(
                  label: 'Supabase User ID',
                  value: account.id,
                  isMono: true,
                  trailing: IconButton(
                    tooltip: 'Copy UUID',
                    onPressed: () => _copyUuid(account.id),
                    icon: const Icon(
                      Icons.copy_rounded,
                      size: 18,
                      color: KinetixColors.cobaltElectric,
                    ),
                  ),
                ),
                const Divider(height: 20),
                _TelemetryRow(
                  label: 'Account Created',
                  value: dateFmt.format(account.createdAt.toLocal()),
                  isMono: true,
                ),
                const Divider(height: 20),
                _TelemetryRow(
                  label: 'Last Sign-In',
                  value: account.lastSignInAt != null
                      ? dateFmt.format(account.lastSignInAt!.toLocal())
                      : 'Active session',
                  isMono: true,
                ),
                const Divider(height: 20),
                _TelemetryRow(
                  label: 'Session Mode',
                  value: account.rememberSession
                      ? 'Persistent (Remembered)'
                      : 'Ephemeral (Single Launch)',
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          KinetixActionButton(
            key: const Key('profile_logout_button'),
            label: 'Sign Out Securely',
            icon: Icons.logout_rounded,
            variant: KinetixButtonVariant.danger,
            isLoading: state.isBusy,
            onPressed: _confirmSignOut,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(identityControllerProvider);
    final account = state.account;
    if (account == null) {
      return const SizedBox.shrink();
    }

    _syncControllersIfAccountChanged(account);

    if (widget.embedded) {
      return _buildContent(context, account, state);
    }

    return KinetixSplitCanopyScaffold(
      showBackButton: true,
      sheetBackground: KinetixColors.alabasterIce,
      canopyTopPadding: 12,
      canopyBottomPadding: 24,
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'IDENTITY PROFILE',
            style: KinetixTypography.mono(
              11,
              weight: FontWeight.w700,
              color: KinetixColors.glacierCyan,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Account Profile',
            style: KinetixTypography.display(
              28,
              weight: FontWeight.w800,
              color: KinetixColors.pureWhite,
            ),
          ),
        ],
      ),
      body: _buildContent(context, account, state),
    );
  }
}

class _TelemetryRow extends StatelessWidget {
  const _TelemetryRow({
    required this.label,
    required this.value,
    this.isMono = false,
    this.trailing,
  });

  final String label;
  final String value;
  final bool isMono;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: KinetixTypography.label(
                  10,
                  weight: FontWeight.w700,
                  color: KinetixColors.slateMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: isMono
                    ? KinetixTypography.mono(
                        12.5,
                        weight: FontWeight.w600,
                        color: KinetixColors.midnightNavy,
                      )
                    : KinetixTypography.body(
                        14,
                        weight: FontWeight.w600,
                        color: KinetixColors.midnightNavy,
                      ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
