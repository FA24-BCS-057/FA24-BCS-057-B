import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/config/app_config.dart';
import '../../core/models/votex_models.dart';
import '../../core/motion/scroll_animations.dart';
import '../../core/navigation/votex_transitions.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/votex_theme.dart';
import '../../core/widgets/votex_widgets.dart';
import '../auth/welcome_and_auth_screens.dart';
import '../elections/election_detail_screen.dart';

class TrusteeShell extends ConsumerStatefulWidget {
  const TrusteeShell({super.key});

  @override
  ConsumerState<TrusteeShell> createState() => _TrusteeShellState();
}

class _TrusteeShellState extends ConsumerState<TrusteeShell> {
  final ScrollController _dashScroll = ScrollController();
  int _tab = 0;
  bool _loading = true;
  String? _error;

  Map<String, dynamic> _trusteeMeta = {};
  List<ElectionModel> _pendingActions = [];
  List<ElectionModel> _assignedElections = [];
  List<Map<String, dynamic>> _completedHistory = [];

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  @override
  void dispose() {
    _dashScroll.dispose();
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/trustee/dashboard');
      setState(() {
        _trusteeMeta = (res['trustee'] as Map<String, dynamic>? ?? {});
        _pendingActions = (res['pendingActions'] as List<dynamic>? ?? [])
            .map((e) => ElectionModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _assignedElections = (res['assignedElections'] as List<dynamic>? ?? [])
            .map((e) => ElectionModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _completedHistory = (res['completedActions'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Unable to connect to the Trustee portal. Please try again.';
        _loading = false;
      });
    }
  }

  Future<void> _approveTally(ElectionModel election) async {
    final slot = _trusteeMeta['trusteeSlot'] ?? 1;
    final confirmed = await showVotexAnimatedDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.verified_user_rounded, color: VotexColors.champagneGold),
            const SizedBox(width: 10),
            Expanded(child: Text('Certify Results (Trustee #$slot)')),
          ],
        ),
        content: Text(
          'Confirm your independent approval to release the official count for "${election.title}" (Round ${election.currentRound}).\n\n'
          'Current Approval Progress: ${election.trusteeApprovals} of 2 required trustees.\n'
          'No single trustee can publish results alone, and individual votes remain strictly private.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          VotexGradientButton(
            label: 'Confirm & Sign Approval',
            icon: Icons.draw_rounded,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final sigDigest = sha256
        .convert(utf8.encode(
            'VOTEX-TRUSTEE-SIG:${election.id}:${election.currentRound}:$slot:${DateTime.now().millisecondsSinceEpoch}'))
        .toString();

    try {
      final res = await ref.read(apiClientProvider).post(
        '/trustee/elections/${election.id}/approve-tally',
        {'signatureHex': '0x$sigDigest'},
      );
      if (!mounted) return;
      final quorumReached = res['quorumReached'] == true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            quorumReached
                ? '2-of-3 Trustee approval complete! Official results have been published.'
                : 'Your approval has been recorded (1 of 2). Awaiting one more Trustee.',
          ),
        ),
      );
      _loadDashboard();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _voidLowTurnout(ElectionModel election) async {
    try {
      await ref
          .read(apiClientProvider)
          .post('/trustee/elections/${election.id}/void-insufficient-turnout');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Election marked Void due to insufficient voter turnout.'),
        ),
      );
      _loadDashboard();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _logout() async {
    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      votexSlideFadeRoute(const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final slot = _trusteeMeta['trusteeSlot'] ?? user?.trusteeProfile?.trusteeSlot ?? 1;

    return VotexAdaptiveShell(
      roleLabel: 'ELECTION TRUSTEE #$slot OF 3',
      roleAccent: VotexColors.electricViolet,
      userName: user?.fullName ?? 'Trustee',
      userSubtitle: user?.email ?? '',
      selectedIndex: _tab,
      onSelectIndex: (i) => setState(() => _tab = i),
      onRefresh: _loadDashboard,
      onLogout: _logout,
      items: [
        VotexNavItem(
          label: 'Dashboard',
          icon: Icons.gavel_outlined,
          activeIcon: Icons.gavel_rounded,
          badgeCount: _pendingActions.length,
          group: 'OVERVIEW',
        ),
        const VotexNavItem(
          label: 'Approvals',
          icon: Icons.draw_outlined,
          activeIcon: Icons.draw_rounded,
          group: 'CERTIFICATION',
        ),
        const VotexNavItem(
          label: 'History',
          icon: Icons.history_rounded,
          activeIcon: Icons.history_rounded,
          group: 'CERTIFICATION',
        ),
        const VotexNavItem(
          label: 'Governance',
          icon: Icons.security_outlined,
          activeIcon: Icons.security_rounded,
          group: 'ACCOUNT',
        ),
      ],
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(22),
              children: const [
                VotexSkeletonBox(height: 165),
                SizedBox(height: 16),
                VotexSkeletonBox(height: 210),
              ],
            )
          : _error != null
              ? VotexEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Trustee Portal Unavailable',
                  subtitle: _error!,
                  actionLabel: 'Retry',
                  onAction: _loadDashboard,
                )
              : switch (_tab) {
                  0 => _buildDashboardTab(context, slot),
                  1 => _buildSigningTab(context),
                  2 => _buildHistoryTab(context),
                  _ => _buildGovernanceTab(context, slot),
                },
    );
  }

  Widget _buildDashboardTab(BuildContext context, dynamic slot) {
    final isDesktop = AppConfig.isDesktopLayout(context);
    return Column(
      children: [
        VotexScrollProgressLine(controller: _dashScroll),
        Expanded(
          child: CustomScrollView(
            controller: _dashScroll,
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(26),
                    decoration: BoxDecoration(
                      gradient: VotexColors.heroGradient,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: VotexColors.electricViolet.withOpacity(0.42),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            VotexStatusBadge(
                              label: 'INDEPENDENT TRUSTEE #$slot OF 3',
                              color: VotexColors.champagneGold,
                              icon: Icons.verified_user_rounded,
                            ),
                            const VotexStatusBadge(
                              label: '2-OF-3 APPROVAL POLICY',
                              color: VotexColors.emerald,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Election Tally Certification Console',
                          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                fontSize: isDesktop ? 28 : 22,
                              ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Review closed elections and submit your independent sign-off to release verified official results.',
                          style: TextStyle(
                              color: VotexColors.secondaryText, fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isDesktop ? 3 : 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: isDesktop ? 1.55 : 1.18,
                  ),
                  delegate: SliverChildListDelegate([
                    VotexScrollReveal(
                      delay: const Duration(milliseconds: 40),
                      child: VotexMetricTile(
                        label: 'Pending Approvals',
                        value: '${_pendingActions.length}',
                        numericValue: _pendingActions.length,
                        icon: Icons.pending_actions_rounded,
                        accent: VotexColors.champagneGold,
                      ),
                    ),
                    VotexScrollReveal(
                      delay: const Duration(milliseconds: 110),
                      child: VotexMetricTile(
                        label: 'Assigned Elections',
                        value: '${_assignedElections.length}',
                        numericValue: _assignedElections.length,
                        icon: Icons.how_to_vote_rounded,
                        accent: VotexColors.electricViolet,
                      ),
                    ),
                    VotexScrollReveal(
                      delay: const Duration(milliseconds: 180),
                      child: VotexMetricTile(
                        label: 'Completed Sign-Offs',
                        value: '${_completedHistory.length}',
                        numericValue: _completedHistory.length,
                        icon: Icons.check_circle_rounded,
                        accent: VotexColors.emerald,
                      ),
                    ),
                  ]),
                ),
              ),
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(22, 26, 22, 12),
                sliver: SliverToBoxAdapter(
                  child: VotexSectionHeader(
                    title: 'Elections Awaiting Your Approval',
                    subtitle: 'Jointly certify tallies once voting windows close',
                    accent: VotexColors.neonCyan,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 32),
                sliver: _pendingActions.isEmpty
                    ? const SliverToBoxAdapter(
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.all(22),
                            child: Text(
                              'No elections currently require your approval. Elections appear here automatically once voting closes.',
                            ),
                          ),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, idx) => VotexScrollReveal(
                            delay: Duration(milliseconds: idx * 75),
                            child: _buildTrusteeElectionCard(
                                context, _pendingActions[idx]),
                          ),
                          childCount: _pendingActions.length,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSigningTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const VotexSectionHeader(
          title: 'Assigned Elections & Quorum Progress',
          subtitle: '2 of 3 independent trustees required to unlock results',
        ),
        const SizedBox(height: 16),
        if (_assignedElections.isEmpty)
          const VotexEmptyState(
            icon: Icons.assignment_outlined,
            title: 'No Assigned Elections',
            subtitle: 'Assigned elections will appear here as soon as they are scheduled.',
          )
        else
          ..._assignedElections.asMap().entries.map(
                (entry) => VotexScrollReveal(
                  delay: Duration(milliseconds: entry.key * 75),
                  child: _buildTrusteeElectionCard(context, entry.value),
                ),
              ),
      ],
    );
  }

  Widget _buildTrusteeElectionCard(BuildContext context, ElectionModel el) {
    final quorumRatio = (el.trusteeApprovals / 2).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: VotexColors.cardSheenGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: el.canApproveNow
              ? VotexColors.neonCyan.withOpacity(0.45)
              : VotexColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VotexStatusBadge.fromStatus(el.status),
              const SizedBox(width: 8),
              VotexStatusBadge(
                label: '${el.trusteeApprovals} / 2 APPROVED',
                color: el.trusteeApprovals >= 2
                    ? VotexColors.emerald
                    : VotexColors.champagneGold,
              ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  votexSlideFadeRoute(ElectionDetailScreen(electionId: el.id)),
                ),
                child: const Text('Inspect'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(el.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Round ${el.currentRound} • Votes Recorded: ${el.submittedBallots} (Minimum Turnout Required: ${el.minSubmittedBallots})',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 9,
              color: VotexColors.midnightBlue,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: quorumRatio == 0 ? 0.04 : quorumRatio,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: VotexColors.royalCyanGradient,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (el.canApproveNow)
                VotexGradientButton(
                  label: 'Approve & Certify Tally',
                  icon: Icons.draw_rounded,
                  onPressed: () => _approveTally(el),
                ),
              if (el.insufficientTurnoutVoidable)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: VotexColors.danger),
                  onPressed: () => _voidLowTurnout(el),
                  icon: const Icon(Icons.block_rounded, size: 17),
                  label: const Text('Declare Void (Low Turnout)'),
                ),
              if (el.myApprovalSubmitted)
                const VotexStatusBadge(
                  label: 'YOUR APPROVAL RECORDED',
                  color: VotexColors.emerald,
                  icon: Icons.check_rounded,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab(BuildContext context) {
    final df = DateFormat('MMM dd, yyyy • hh:mm a');
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const VotexSectionHeader(
          title: 'Completed Certification History',
          subtitle: 'Verified election approvals signed by your account',
          accent: VotexColors.emerald,
        ),
        const SizedBox(height: 14),
        if (_completedHistory.isEmpty)
          const VotexEmptyState(
            icon: Icons.history_rounded,
            title: 'No Completed Approvals Yet',
            subtitle: 'Your election certification history will be recorded here.',
          )
        else
          ..._completedHistory.asMap().entries.map(
                (entry) {
                  final h = entry.value;
                  return VotexScrollReveal(
                    delay: Duration(milliseconds: entry.key * 65),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        gradient: VotexColors.cardSheenGradient,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: VotexColors.borderSubtle),
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: VotexColors.emeraldCyanGradient,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.verified_rounded,
                              color: VotexColors.deepObsidian),
                        ),
                        title: Text('${h['electionTitle']} (Round ${h['roundNumber']})',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          'Status: Approval Verified • ${df.format(DateTime.tryParse(h['approvedAt']?.toString() ?? '')?.toLocal() ?? DateTime.now())}',
                        ),
                      ),
                    ),
                  );
                },
              ),
      ],
    );
  }

  Widget _buildGovernanceTab(BuildContext context, dynamic slot) {
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        VotexScrollReveal(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: VotexColors.cardSheenGradient,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: VotexColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Independent Trustee Safeguards',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 14),
                Text('• Appointed Role: Independent Trustee #$slot of 3'),
                const SizedBox(height: 8),
                const Text('• Role Separation: Strictly independent from Election Administrators.'),
                const SizedBox(height: 8),
                const Text('• Approval Quorum: At least 2 of 3 Trustees must approve before results unlock.'),
                const SizedBox(height: 8),
                const Text('• Voter Privacy: Individual ballot choices are never accessible to Trustees.'),
                const SizedBox(height: 22),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: VotexColors.danger),
                  onPressed: _logout,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Sign Out of Trustee Portal'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
