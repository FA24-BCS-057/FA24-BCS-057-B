import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/kinetix_router_app.dart';
import '../../../../core/components/connection_config_sheet.dart';
import '../../../../core/components/kinetix_constellation_painter.dart';
import '../../../../core/components/kinetix_toast.dart';
import '../../../../core/theme/kinetix_design_system.dart';
import '../../../identity/domain/models/identity_account.dart';
import '../../../identity/presentation/state/identity_controller.dart';
import '../../../profile/presentation/views/account_profile_view.dart';

enum _WorkspaceSection { identityHub, accountProfile }

/// Authenticated Workspace Dashboard featuring:
/// - Collapsing Midnight Navy [SliverAppBar] Passport Header
/// - Interactive Digital Identity Passport Card (Email, copyable Monospace UUID,
///   Verified Seal, Member Since)
/// - Top Drawer-free Segmented Control switching between Identity Hub & Account Profile
/// - Quick Security Action Tiles, Session Security Card, and confirmed Logout.
class IdentityHomeView extends ConsumerStatefulWidget {
  const IdentityHomeView({super.key});

  @override
  ConsumerState<IdentityHomeView> createState() => _IdentityHomeViewState();
}

class _IdentityHomeViewState extends ConsumerState<IdentityHomeView> {
  _WorkspaceSection _section = _WorkspaceSection.identityHub;

  Future<void> _copyUserId(String userId) async {
    await Clipboard.setData(ClipboardData(text: userId));
    if (!mounted) return;
    KinetixToast.show(
      context,
      message: 'Supabase User ID copied to clipboard.',
      tone: KinetixTone.info,
    );
  }

  Future<void> _confirmSignOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'End Authenticated Session?',
          style: KinetixTypography.display(18, weight: FontWeight.w700),
        ),
        content: Text(
          'You will be signed out of KinetixAuth 057 and returned to the Sign In '
          'gateway.',
          style: KinetixTypography.body(14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Stay Signed In',
              style: KinetixTypography.body(
                14,
                weight: FontWeight.w600,
                color: KinetixColors.slateMuted,
              ),
            ),
          ),
          ElevatedButton(
            key: const Key('home_confirm_logout_button'),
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

    if (shouldSignOut != true || !mounted) return;
    final outcome = await ref.read(identityControllerProvider.notifier).signOut();
    if (!mounted) return;
    if (outcome.success) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        KinetixRoutes.signIn,
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(identityControllerProvider);
    final account = state.account;

    // Defense-in-depth route protection check (ProtectedWorkspaceGate is primary)
    if (!state.isAuthenticated || account == null) {
      return const SizedBox.shrink();
    }

    return Scaffold(
      backgroundColor: KinetixColors.alabasterIce,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 332,
            pinned: true,
            stretch: true,
            automaticallyImplyLeading: false,
            backgroundColor: KinetixColors.midnightNavy,
            titleSpacing: 20,
            title: Row(
              children: [
                const KinetixPrismLogo(size: 28, glow: false),
                const SizedBox(width: 10),
                Text(
                  'KinetixAuth 057',
                  style: KinetixTypography.display(
                    17,
                    weight: FontWeight.w800,
                    color: KinetixColors.pureWhite,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                key: const Key('home_profile_route_button'),
                tooltip: 'Account Profile',
                onPressed: () {
                  setState(() => _section = _WorkspaceSection.accountProfile);
                },
                icon: const Icon(
                  Icons.manage_accounts_outlined,
                  color: KinetixColors.iceTint,
                ),
              ),
              IconButton(
                key: const Key('home_logout_icon_button'),
                tooltip: 'Sign Out',
                onPressed: _confirmSignOut,
                icon: const Icon(
                  Icons.logout_rounded,
                  color: KinetixColors.glacierCyan,
                ),
              ),
              const SizedBox(width: 6),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: Stack(
                fit: StackFit.expand,
                children: [
                  const CustomPaint(
                    painter: KinetixConstellationPainter(showBottomCurve: true),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 62, 20, 18),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: _DigitalIdentityPassportCard(
                          account: account,
                          onCopyUuid: () => _copyUserId(account.id),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Top Segmented Control (Drawer-free Tab Switcher)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: _WorkspaceSegmentedSwitcher(
                activeSection: _section,
                onChanged: (next) => setState(() => _section = next),
              ),
            ),
          ),

          // Active workspace body
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            sliver: SliverToBoxAdapter(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _section == _WorkspaceSection.identityHub
                    ? _IdentityHubPanel(
                        key: const ValueKey('identity_hub_panel'),
                        account: account,
                        state: state,
                        onCopyUuid: () => _copyUserId(account.id),
                        onOpenProfileTab: () {
                          setState(
                            () => _section = _WorkspaceSection.accountProfile,
                          );
                        },
                        onOpenStandaloneProfile: () {
                          Navigator.of(context).pushNamed(KinetixRoutes.profile);
                        },
                        onOpenCloudConfig: () =>
                            ConnectionConfigSheet.show(context),
                        onLogout: _confirmSignOut,
                      )
                    : const AccountProfileView(
                        key: ValueKey('embedded_account_profile'),
                        embedded: true,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive Digital Identity Passport Card inside the collapsing Navy canopy.
class _DigitalIdentityPassportCard extends StatelessWidget {
  const _DigitalIdentityPassportCard({
    required this.account,
    required this.onCopyUuid,
  });

  final IdentityAccount account;
  final VoidCallback onCopyUuid;

  @override
  Widget build(BuildContext context) {
    final memberSince = DateFormat('MMM d, yyyy').format(
      account.createdAt.toLocal(),
    );

    return Container(
      key: const Key('digital_identity_passport_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF10284D),
            Color(0xFF0A1B36),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: KinetixColors.glacierCyan.withOpacity(0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.32),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DIGITAL IDENTITY PASSPORT',
                      style: KinetixTypography.mono(
                        9.5,
                        weight: FontWeight.w700,
                        color: KinetixColors.glacierCyan,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Welcome, ${account.displayName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KinetixTypography.display(
                        20,
                        weight: FontWeight.w800,
                        color: KinetixColors.pureWhite,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Verified Seal Badge
              Container(
                key: const Key('passport_verified_seal'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: account.emailVerified
                      ? KinetixColors.emeraldSuccess.withOpacity(0.18)
                      : KinetixColors.amberWarning.withOpacity(0.20),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: account.emailVerified
                        ? KinetixColors.emeraldSuccess.withOpacity(0.7)
                        : KinetixColors.amberWarning.withOpacity(0.7),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      account.emailVerified
                          ? Icons.verified_rounded
                          : Icons.hourglass_top_rounded,
                      size: 13,
                      color: account.emailVerified
                          ? KinetixColors.emeraldSuccess
                          : KinetixColors.amberWarning,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      account.emailVerified ? 'VERIFIED' : 'PENDING',
                      style: KinetixTypography.mono(
                        9.5,
                        weight: FontWeight.w700,
                        color: KinetixColors.pureWhite,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            account.email,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: KinetixTypography.body(
              13.5,
              weight: FontWeight.w500,
              color: KinetixColors.iceTint.withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 14),

          // Interactive 1-Tap Copyable Monospace UUID bar
          InkWell(
            key: const Key('passport_copy_uuid_tile'),
            onTap: onCopyUuid,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: KinetixColors.midnightNavy.withOpacity(0.75),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: KinetixColors.navyLine),
              ),
              child: Row(
                children: [
                  Text(
                    'UUID',
                    style: KinetixTypography.mono(
                      10,
                      weight: FontWeight.w700,
                      color: KinetixColors.glacierCyan,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      account.id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KinetixTypography.mono(
                        11.5,
                        color: KinetixColors.pureWhite,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.copy_rounded,
                    size: 15,
                    color: KinetixColors.glacierCyan,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 13,
                color: KinetixColors.iceTint.withOpacity(0.7),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'MEMBER SINCE $memberSince',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KinetixTypography.mono(
                    10,
                    weight: FontWeight.w600,
                    color: KinetixColors.iceTint.withOpacity(0.78),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'FA24-BCS-057',
                style: KinetixTypography.mono(
                  10,
                  weight: FontWeight.w700,
                  color: KinetixColors.glacierCyan.withOpacity(0.9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Drawer-free Top Segmented Control between Identity Hub and Account Profile.
class _WorkspaceSegmentedSwitcher extends StatelessWidget {
  const _WorkspaceSegmentedSwitcher({
    required this.activeSection,
    required this.onChanged,
  });

  final _WorkspaceSection activeSection;
  final ValueChanged<_WorkspaceSection> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: KinetixColors.pureWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: KinetixColors.slateBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentPill(
              key: const Key('segment_identity_hub'),
              label: 'Identity Hub',
              icon: Icons.shield_outlined,
              selected: activeSection == _WorkspaceSection.identityHub,
              onTap: () => onChanged(_WorkspaceSection.identityHub),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _SegmentPill(
              key: const Key('segment_account_profile'),
              label: 'Account Profile',
              icon: Icons.badge_outlined,
              selected: activeSection == _WorkspaceSection.accountProfile,
              onTap: () => onChanged(_WorkspaceSection.accountProfile),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? KinetixColors.midnightNavy : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected
                  ? KinetixColors.glacierCyan
                  : KinetixColors.slateMuted,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KinetixTypography.body(
                  13.5,
                  weight: FontWeight.w700,
                  color: selected
                      ? KinetixColors.pureWhite
                      : KinetixColors.slateMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Main dashboard panel displayed under the "Identity Hub" tab.
class _IdentityHubPanel extends StatelessWidget {
  const _IdentityHubPanel({
    super.key,
    required this.account,
    required this.state,
    required this.onCopyUuid,
    required this.onOpenProfileTab,
    required this.onOpenStandaloneProfile,
    required this.onOpenCloudConfig,
    required this.onLogout,
  });

  final IdentityAccount account;
  final IdentityState state;
  final VoidCallback onCopyUuid;
  final VoidCallback onOpenProfileTab;
  final VoidCallback onOpenStandaloneProfile;
  final VoidCallback onOpenCloudConfig;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final createdFmt = DateFormat('MMMM d, yyyy • HH:mm').format(
      account.createdAt.toLocal(),
    );
    final lastSignInFmt = account.lastSignInAt != null
        ? DateFormat('MMM d, yyyy • HH:mm')
            .format(account.lastSignInAt!.toLocal())
        : 'Current active session';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'QUICK SECURITY ACTIONS',
          style: KinetixTypography.label(
            11,
            weight: FontWeight.w700,
            color: KinetixColors.slateMuted,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.copy_all_rounded,
                title: 'Copy UUID',
                subtitle: account.shortId,
                onTap: onCopyUuid,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.edit_note_rounded,
                title: 'Edit Profile',
                subtitle: 'Sync to profiles',
                onTap: onOpenProfileTab,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.hub_outlined,
                title: 'Cloud Node',
                subtitle: state.isCloudConfigured ? 'Connected' : 'Configure',
                onTap: onOpenCloudConfig,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.open_in_new_rounded,
                title: 'Full Profile',
                subtitle: 'Dedicated view',
                onTap: onOpenStandaloneProfile,
              ),
            ),
          ],
        ),

        const SizedBox(height: 22),
        Text(
          'SESSION SECURITY TELEMETRY',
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
              _SecurityMetaRow(
                icon: Icons.verified_user_outlined,
                label: 'Email Verification Status',
                value: account.emailVerified
                    ? 'Verified via Supabase Auth'
                    : 'Pending confirmation',
                badgeColor: account.emailVerified
                    ? KinetixColors.emeraldSuccess
                    : KinetixColors.amberWarning,
              ),
              const Divider(height: 22),
              _SecurityMetaRow(
                icon: Icons.schedule_rounded,
                label: 'Account Created',
                value: createdFmt,
                isMono: true,
              ),
              const Divider(height: 22),
              _SecurityMetaRow(
                icon: Icons.login_rounded,
                label: 'Last Authenticated',
                value: lastSignInFmt,
                isMono: true,
              ),
              const Divider(height: 22),
              _SecurityMetaRow(
                icon: Icons.lock_clock_outlined,
                label: 'Session Persistence',
                value: account.rememberSession
                    ? 'Remembered on this device (PKCE)'
                    : 'Single-launch ephemeral session',
              ),
              if (account.department.isNotEmpty) ...[
                const Divider(height: 22),
                _SecurityMetaRow(
                  icon: Icons.apartment_rounded,
                  label: 'Department',
                  value: account.department,
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 20),
        InkWell(
          key: const Key('home_logout_tile'),
          onTap: onLogout,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: KinetixColors.crimsonSoft.withOpacity(0.6),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: KinetixColors.crimsonError.withOpacity(0.35),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: KinetixColors.crimsonError.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.logout_rounded,
                    color: KinetixColors.crimsonError,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sign Out of Session',
                        style: KinetixTypography.body(
                          14.5,
                          weight: FontWeight.w700,
                          color: KinetixColors.crimsonError,
                        ),
                      ),
                      Text(
                        'Revoke current JWT & lock Digital Identity Passport',
                        style: KinetixTypography.body(
                          12,
                          color: const Color(0xFF991B1B),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: KinetixColors.crimsonError,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: KinetixColors.pureWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: KinetixColors.slateBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: KinetixColors.iceTint,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                color: KinetixColors.cobaltElectric,
                size: 20,
              ),
            ),
            const SizedBox(height: 12),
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
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KinetixTypography.mono(
                11,
                color: KinetixColors.slateMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecurityMetaRow extends StatelessWidget {
  const _SecurityMetaRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isMono = false,
    this.badgeColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isMono;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: (badgeColor ?? KinetixColors.cobaltElectric)
                .withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: badgeColor ?? KinetixColors.cobaltElectric,
          ),
        ),
        const SizedBox(width: 12),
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
              const SizedBox(height: 3),
              Text(
                value,
                style: isMono
                    ? KinetixTypography.mono(
                        12.5,
                        weight: FontWeight.w600,
                        color: KinetixColors.midnightNavy,
                      )
                    : KinetixTypography.body(
                        13.5,
                        weight: FontWeight.w600,
                        color: KinetixColors.midnightNavy,
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
