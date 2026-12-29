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
import '../kyc/kyc_verification_center_screen.dart';
import '../voting/voting_booth_screen.dart';

class VoterShell extends ConsumerStatefulWidget {
  const VoterShell({super.key});

  @override
  ConsumerState<VoterShell> createState() => _VoterShellState();
}

class _VoterShellState extends ConsumerState<VoterShell> {
  final ScrollController _dashScroll = ScrollController();
  int _tab = 0;
  bool _loading = true;
  String? _error;

  String _welcomeName = '';
  String _verificationStatus = 'pending';
  String _evtBalance = '0';
  String _constituency = 'NA-01';
  List<ElectionModel> _activeElections = [];
  List<ElectionModel> _upcomingElections = [];
  List<ElectionModel> _completedElections = [];
  List<VotingHistoryModel> _votingHistory = [];
  List<NotificationModel> _notifications = [];
  String _electionFilter = 'all';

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
      final api = ref.read(apiClientProvider);
      final dash = await api.get('/elections/voter/dashboard');
      final notifRes = await api.get('/system/notifications');
      setState(() {
        _welcomeName = dash['welcomeName']?.toString() ?? '';
        _verificationStatus = dash['verificationStatus']?.toString() ?? 'pending';
        _evtBalance = dash['evtTokenBalance']?.toString() ?? '0';
        _constituency = dash['constituency']?.toString() ?? 'NA-01';
        _activeElections = (dash['activeElections'] as List<dynamic>? ?? [])
            .map((e) => ElectionModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _upcomingElections = (dash['upcomingElections'] as List<dynamic>? ?? [])
            .map((e) => ElectionModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _completedElections = (dash['completedElections'] as List<dynamic>? ?? [])
            .map((e) => ElectionModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _votingHistory = (dash['votingHistory'] as List<dynamic>? ?? [])
            .map((e) => VotingHistoryModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _notifications = (notifRes['notifications'] as List<dynamic>? ?? [])
            .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Unable to connect to the election service. Please check your connection and try again.';
        _loading = false;
      });
    }
  }

  double get _evtFormatted {
    final big = BigInt.tryParse(_evtBalance) ?? BigInt.zero;
    return big / BigInt.from(10).pow(18);
  }

  Future<void> _openCandidateNominationDialog() async {
    final user = ref.read(authProvider).user;
    final nameCtrl = TextEditingController(text: user?.fullName ?? '');
    final partyCtrl = TextEditingController();
    final sloganCtrl = TextEditingController();
    final ageCtrl = TextEditingController(text: '32');
    final addrCtrl = TextEditingController(text: user?.voterProfile?.address ?? 'Islamabad');
    final manifestoCtrl = TextEditingController();

    final submitted = await showVotexAnimatedDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.workspace_premium_rounded, color: VotexColors.champagneGold),
            SizedBox(width: 10),
            Expanded(child: Text('Apply for Candidacy')),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Submit your nomination to the Election Commission for review. Approved candidates cannot vote in their own election.',
                  style: TextStyle(fontSize: 12.5, color: VotexColors.secondaryText),
                ),
                const SizedBox(height: 14),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                const SizedBox(height: 10),
                TextField(controller: partyCtrl, decoration: const InputDecoration(labelText: 'Party Name / Affiliation')),
                const SizedBox(height: 10),
                TextField(controller: sloganCtrl, decoration: const InputDecoration(labelText: 'Campaign Slogan')),
                const SizedBox(height: 10),
                TextField(controller: ageCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Age (25+)')),
                const SizedBox(height: 10),
                TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'City / Address')),
                const SizedBox(height: 10),
                TextField(controller: manifestoCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Manifesto Summary')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          VotexGradientButton(
            label: 'Submit Application',
            onPressed: () async {
              try {
                await ref.read(apiClientProvider).post('/elections/candidate-apply', {
                  'fullName': nameCtrl.text.trim(),
                  'partyName': partyCtrl.text.trim(),
                  'partySlogan': sloganCtrl.text.trim(),
                  'age': int.tryParse(ageCtrl.text.trim()) ?? 30,
                  'address': addrCtrl.text.trim(),
                  'manifesto': manifestoCtrl.text.trim(),
                });
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            },
          ),
        ],
      ),
    );
    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Candidacy application submitted for review.')),
      );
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
    final unread = _notifications.where((n) => !n.isRead).length;

    return VotexAdaptiveShell(
      roleLabel: 'CITIZEN VOTER PORTAL',
      roleAccent: VotexColors.neonCyan,
      userName: user?.fullName ?? _welcomeName,
      userSubtitle: user?.email ?? '',
      selectedIndex: _tab,
      onSelectIndex: (i) => setState(() => _tab = i),
      onRefresh: _loadDashboard,
      onLogout: _logout,
      topActions: [
        Tooltip(
          message: 'Identity Verification Center',
          child: IconButton(
            icon: const Icon(Icons.verified_user_rounded, color: VotexColors.emerald),
            onPressed: () async {
              await Navigator.of(context).push(
                votexSlideFadeRoute(const KycVerificationCenterScreen()),
              );
              _loadDashboard();
            },
          ),
        ),
      ],
      items: [
        const VotexNavItem(
          label: 'Dashboard',
          icon: Icons.space_dashboard_outlined,
          activeIcon: Icons.space_dashboard_rounded,
          group: 'OVERVIEW',
        ),
        const VotexNavItem(
          label: 'Elections',
          icon: Icons.how_to_vote_outlined,
          activeIcon: Icons.how_to_vote_rounded,
          group: 'OVERVIEW',
        ),
        VotexNavItem(
          label: 'Alerts',
          icon: Icons.notifications_outlined,
          activeIcon: Icons.notifications_rounded,
          badgeCount: unread,
          group: 'ENGAGEMENT',
        ),
        const VotexNavItem(
          label: 'Guides',
          icon: Icons.menu_book_outlined,
          activeIcon: Icons.menu_book_rounded,
          group: 'ENGAGEMENT',
        ),
        const VotexNavItem(
          label: 'Profile',
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
          group: 'ACCOUNT',
        ),
      ],
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(22),
              children: const [
                VotexSkeletonBox(height: 195),
                SizedBox(height: 16),
                VotexSkeletonBox(height: 120),
                SizedBox(height: 16),
                VotexSkeletonBox(height: 210),
              ],
            )
          : _error != null
              ? VotexEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Connection Interrupted',
                  subtitle: _error!,
                  actionLabel: 'Retry',
                  onAction: _loadDashboard,
                )
              : switch (_tab) {
                  0 => _buildDashboardTab(context, user),
                  1 => _buildElectionsTab(context),
                  2 => _buildNotificationsTab(context),
                  3 => _buildGuidelinesTab(context),
                  _ => _buildProfileTab(context, user),
                },
    );
  }

  /// Scroll-driven Premium Voter Dashboard with Parallax Hero, Animated KPIs,
  /// Featured Election Spotlight, Readiness Milestone Bar, Candidate Highlights & History.
  Widget _buildDashboardTab(BuildContext context, VotexUserModel? user) {
    final isDesktop = AppConfig.isDesktopLayout(context);
    final df = DateFormat('MMM dd, yyyy • hh:mm a');
    final isVerified = _verificationStatus == 'approved';
    final hasCastAny = _votingHistory.isNotEmpty;
    final featured = _activeElections.isNotEmpty ? _activeElections.first : null;
    final candidateHighlights = featured?.candidates ?? [];

    return Column(
      children: [
        VotexScrollProgressLine(controller: _dashScroll),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadDashboard,
            child: CustomScrollView(
              controller: _dashScroll,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // 1. Scroll-Reactive Cinematic Hero Banner
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                  sliver: SliverToBoxAdapter(
                    child: AnimatedBuilder(
                      animation: _dashScroll,
                      builder: (context, child) {
                        final offset = _dashScroll.hasClients ? _dashScroll.offset : 0.0;
                        final shrink = (offset / 280).clamp(0.0, 1.0);
                        return Transform.scale(
                          scale: 1.0 - (shrink * 0.03),
                          alignment: Alignment.topCenter,
                          child: Opacity(
                            opacity: (1.0 - shrink * 0.35).clamp(0.65, 1.0),
                            child: child,
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(26),
                        decoration: BoxDecoration(
                          gradient: VotexColors.heroGradient,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: VotexColors.electricViolet.withOpacity(0.38),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: VotexColors.electricViolet.withOpacity(0.14),
                              blurRadius: 32,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                VotexStatusBadge.fromStatus(_verificationStatus),
                                VotexStatusBadge(
                                  label: _evtFormatted >= 1.0
                                      ? '1 VOTING PASS READY'
                                      : 'VOTING PASS USED',
                                  color: _evtFormatted >= 1.0
                                      ? VotexColors.champagneGold
                                      : VotexColors.secondaryText,
                                  icon: Icons.confirmation_number_rounded,
                                ),
                                if (featured != null)
                                  VotexCountdownPill(targetTime: featured.endTime),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'Welcome back, ${_welcomeName.isEmpty ? (user?.fullName ?? 'Citizen') : _welcomeName}',
                              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                                    fontSize: isDesktop ? 30 : 24,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Constituency: $_constituency • Verified Citizen Voter',
                              style: const TextStyle(
                                color: VotexColors.secondaryText,
                                fontSize: 13.5,
                              ),
                            ),
                            if (featured != null) ...[
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: VotexColors.deepObsidian.withOpacity(0.45),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: VotexColors.borderSubtle),
                                ),
                                child: Wrap(
                                  spacing: 16,
                                  runSpacing: 12,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  alignment: WrapAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'FEATURED ACTIVE POLL • ROUND ${featured.currentRound}',
                                          style: VotexTypography.sans(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.0,
                                            color: VotexColors.neonCyan,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          featured.title,
                                          style: Theme.of(context).textTheme.titleMedium,
                                        ),
                                      ],
                                    ),
                                    if (featured.viewerIsEligible && !featured.viewerHasVoted)
                                      VotexGradientButton(
                                        label: 'Enter Voting Pool',
                                        icon: Icons.how_to_vote_rounded,
                                        onPressed: () async {
                                          await Navigator.of(context).push(
                                            votexScaleRevealRoute(
                                                VotingBoothScreen(election: featured)),
                                          );
                                          _loadDashboard();
                                        },
                                      )
                                    else
                                      OutlinedButton(
                                        onPressed: () async {
                                          await Navigator.of(context).push(
                                            votexSlideFadeRoute(
                                                ElectionDetailScreen(electionId: featured.id)),
                                          );
                                          _loadDashboard();
                                        },
                                        child: const Text('Inspect Election'),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // 2. Animated Multi-Column KPI Bento Grid
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isDesktop ? 4 : 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: isDesktop ? 1.48 : 1.15,
                    ),
                    delegate: SliverChildListDelegate([
                      VotexScrollReveal(
                        delay: const Duration(milliseconds: 40),
                        child: VotexMetricTile(
                          label: 'Active Elections',
                          value: '${_activeElections.length}',
                          numericValue: _activeElections.length,
                          icon: Icons.how_to_vote_rounded,
                          accent: VotexColors.neonCyan,
                        ),
                      ),
                      VotexScrollReveal(
                        delay: const Duration(milliseconds: 100),
                        child: VotexMetricTile(
                          label: 'Upcoming Polls',
                          value: '${_upcomingElections.length}',
                          numericValue: _upcomingElections.length,
                          icon: Icons.event_available_rounded,
                          accent: VotexColors.electricViolet,
                        ),
                      ),
                      VotexScrollReveal(
                        delay: const Duration(milliseconds: 160),
                        child: VotexMetricTile(
                          label: 'Voting Pass (EVT)',
                          value: _evtFormatted >= 1.0 ? '1 Ready' : 'Used',
                          icon: Icons.confirmation_number_rounded,
                          accent: VotexColors.champagneGold,
                          subtitle: 'One pass per round',
                        ),
                      ),
                      VotexScrollReveal(
                        delay: const Duration(milliseconds: 220),
                        child: VotexMetricTile(
                          label: 'Participation',
                          value: '${_votingHistory.length}',
                          numericValue: _votingHistory.length,
                          icon: Icons.verified_rounded,
                          accent: VotexColors.emerald,
                          subtitle: 'Choices stay private',
                        ),
                      ),
                    ]),
                  ),
                ),

                // 3. Connected Civic Readiness Progress Bar
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
                  sliver: SliverToBoxAdapter(
                    child: VotexScrollReveal(
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: VotexColors.cardSheenGradient,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: VotexColors.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Civic Voting Readiness',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  hasCastAny
                                      ? '3 of 3 Complete'
                                      : (isVerified ? '2 of 3 Ready' : '1 of 3 Pending'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: VotexColors.emerald,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: hasCastAny ? 1.0 : (isVerified ? 0.68 : 0.34),
                                minHeight: 7,
                                backgroundColor: VotexColors.midnightBlue,
                                valueColor:
                                    const AlwaysStoppedAnimation(VotexColors.emerald),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 18,
                              runSpacing: 10,
                              children: [
                                const _ReadinessStep(
                                    label: 'Registration Submitted', done: true),
                                _ReadinessStep(
                                    label: 'NADRA Approved & Pass Issued',
                                    done: isVerified),
                                _ReadinessStep(
                                    label: 'Vote Recorded Securely', done: hasCastAny),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // 4. Open Voting Pools Section
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 12),
                  sliver: SliverToBoxAdapter(
                    child: VotexSectionHeader(
                      title: 'Featured & Open Elections',
                      subtitle: 'Live polls accepting verified citizen ballots',
                      accent: VotexColors.neonCyan,
                      trailing: TextButton(
                        onPressed: () => setState(() => _tab = 1),
                        child: const Text('View All'),
                      ),
                    ),
                  ),
                ),
                if (_activeElections.isEmpty)
                  const SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 22),
                    sliver: SliverToBoxAdapter(
                      child: Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No elections are open right now.'),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, idx) {
                          final el = _activeElections[idx];
                          return VotexScrollReveal(
                            delay: Duration(milliseconds: idx * 80),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _FeaturedElectionCard(
                                election: el,
                                onOpenDetails: () async {
                                  await Navigator.of(context).push(
                                    votexSlideFadeRoute(
                                        ElectionDetailScreen(electionId: el.id)),
                                  );
                                  _loadDashboard();
                                },
                                onVoteNow: el.viewerIsEligible && !el.viewerHasVoted
                                    ? () async {
                                        await Navigator.of(context).push(
                                          votexScaleRevealRoute(
                                              VotingBoothScreen(election: el)),
                                        );
                                        _loadDashboard();
                                      }
                                    : null,
                              ),
                            ),
                          );
                        },
                        childCount: _activeElections.length,
                      ),
                    ),
                  ),

                // 5. Candidate Highlights Scroll-Revealed Section
                if (candidateHighlights.isNotEmpty) ...[
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(22, 22, 22, 12),
                    sliver: SliverToBoxAdapter(
                      child: VotexSectionHeader(
                        title: 'Candidate Highlights',
                        subtitle: 'Tap any portrait card to read manifesto & credentials',
                        accent: VotexColors.electricViolet,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: isDesktop ? 2 : 1,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 14,
                        mainAxisExtent: 112,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, i) {
                          final c = candidateHighlights[i];
                          return VotexScrollReveal(
                            delay: Duration(milliseconds: i * 75),
                            child: VotexCandidatePortraitCard(
                              candidate: c,
                              colorIndex: i,
                              onTap: () => Navigator.of(context).push(
                                votexScaleRevealRoute(
                                    CandidateProfileScreen(candidate: c)),
                              ),
                            ),
                          );
                        },
                        childCount: candidateHighlights.length,
                      ),
                    ),
                  ),
                ],

                // 6. Clean Private Voting History
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(22, 26, 22, 12),
                  sliver: SliverToBoxAdapter(
                    child: VotexSectionHeader(
                      title: 'Your Participation History',
                      subtitle: 'Recorded participation dates — vote choices are never stored',
                      accent: VotexColors.emerald,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 32),
                  sliver: SliverToBoxAdapter(
                    child: _votingHistory.isEmpty
                        ? const VotexScrollReveal(
                            child: Card(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: Text(
                                  'No ballots cast yet. Once you vote, your verified participation record will appear here while keeping your selection completely private.',
                                ),
                              ),
                            ),
                          )
                        : Column(
                            children: _votingHistory
                                .asMap()
                                .entries
                                .map(
                                  (entry) => VotexScrollReveal(
                                    delay: Duration(milliseconds: entry.key * 70),
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 10),
                                      decoration: BoxDecoration(
                                        gradient: VotexColors.cardSheenGradient,
                                        borderRadius: BorderRadius.circular(18),
                                        border:
                                            Border.all(color: VotexColors.borderSubtle),
                                      ),
                                      child: ListTile(
                                        contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 18, vertical: 8),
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
                                        title: Text(entry.value.electionTitle,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                        subtitle: Text(
                                          'Round ${entry.value.roundNumber} • ${df.format(entry.value.participatedAt.toLocal())}\nStatus: Recorded & Verified • Selection Private',
                                        ),
                                        isThreeLine: true,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildElectionsTab(BuildContext context) {
    final all = [..._activeElections, ..._upcomingElections, ..._completedElections];
    final filtered = switch (_electionFilter) {
      'active' => _activeElections,
      'upcoming' => _upcomingElections,
      'completed' => _completedElections,
      _ => all,
    };

    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ...['all', 'active', 'upcoming', 'completed'].map((f) {
              return ChoiceChip(
                label: Text(f.toUpperCase()),
                selected: _electionFilter == f,
                onSelected: (_) => setState(() => _electionFilter = f),
              );
            }),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _openCandidateNominationDialog,
              icon: const Icon(Icons.workspace_premium_outlined,
                  size: 17, color: VotexColors.champagneGold),
              label: const Text('Apply as Candidate'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (filtered.isEmpty)
          const VotexEmptyState(
            icon: Icons.ballot_outlined,
            title: 'No Elections Found',
            subtitle: 'Switch filters or check back when a new election is announced.',
          )
        else
          ...filtered.asMap().entries.map(
                (entry) => VotexScrollReveal(
                  delay: Duration(milliseconds: entry.key * 75),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _FeaturedElectionCard(
                      election: entry.value,
                      onOpenDetails: () async {
                        await Navigator.of(context).push(
                          votexSlideFadeRoute(
                              ElectionDetailScreen(electionId: entry.value.id)),
                        );
                        _loadDashboard();
                      },
                      onVoteNow: entry.value.status == 'active' &&
                              entry.value.viewerIsEligible &&
                              !entry.value.viewerHasVoted
                          ? () async {
                              await Navigator.of(context).push(
                                votexScaleRevealRoute(
                                    VotingBoothScreen(election: entry.value)),
                              );
                              _loadDashboard();
                            }
                          : null,
                    ),
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildNotificationsTab(BuildContext context) {
    final df = DateFormat('MMM dd, hh:mm a');
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Row(
          children: [
            Text('Notifications & Announcements',
                style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            TextButton(
              onPressed: () async {
                await ref.read(apiClientProvider).post('/system/notifications/read-all');
                _loadDashboard();
              },
              child: const Text('Mark All Read'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_notifications.isEmpty)
          const VotexEmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'All Caught Up',
            subtitle: 'Approval updates, election alerts, and confirmations appear here.',
          )
        else
          ..._notifications.asMap().entries.map(
                (entry) {
                  final n = entry.value;
                  return VotexScrollReveal(
                    delay: Duration(milliseconds: entry.key * 60),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        gradient: VotexColors.cardSheenGradient,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: n.isRead
                              ? VotexColors.borderSubtle
                              : VotexColors.neonCyan.withOpacity(0.45),
                        ),
                      ),
                      child: ListTile(
                        leading: Icon(
                          n.isRead
                              ? Icons.notifications_none_rounded
                              : Icons.notifications_active_rounded,
                          color: n.isRead
                              ? VotexColors.secondaryText
                              : VotexColors.neonCyan,
                        ),
                        title: Text(n.title,
                            style: TextStyle(
                                fontWeight:
                                    n.isRead ? FontWeight.w500 : FontWeight.w700)),
                        subtitle:
                            Text('${n.body}\n${df.format(n.createdAt.toLocal())}'),
                        isThreeLine: true,
                        onTap: () async {
                          if (!n.isRead) {
                            await ref
                                .read(apiClientProvider)
                                .patch('/system/notifications/${n.id}/read');
                            _loadDashboard();
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
      ],
    );
  }

  Widget _buildGuidelinesTab(BuildContext context) {
    const faqs = [
      (
        'How is my vote kept completely private?',
        'Your ballot choice is protected the moment you submit it. Neither administrators nor trustees can ever view which candidate you chose, and your voting history never displays your choice.'
      ),
      (
        'How does the one-time Voting Pass (EVT) work?',
        'Once your citizen registration is approved, you receive 1 personal Voting Pass for the active election round. Submitting your ballot uses that pass immediately, guaranteeing one person, one vote.'
      ),
      (
        'How are official results certified?',
        'Independent election trustees jointly verify and approve the final count before results are published. No single person can publish or alter election results.'
      ),
      (
        'What happens if candidates tie?',
        'If an election round ends in a tie, a runoff round is scheduled between the tied candidates. If the final runoff remains tied, the election is declared void rather than picking an arbitrary winner.'
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const VotexSectionHeader(
          title: 'Voting Guide & Citizen Support',
          subtitle: 'Step-by-step instructions and privacy commitments',
        ),
        const SizedBox(height: 16),
        VotexScrollReveal(
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: VotexColors.cardSheenGradient,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: VotexColors.borderSubtle),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('How to Cast Your Official Vote',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5)),
                SizedBox(height: 12),
                Text('1. Register with your legal name, CNIC, and constituency details.'),
                SizedBox(height: 7),
                Text('2. Wait for Election Commission verification and your personal Voting Pass.'),
                SizedBox(height: 7),
                Text('3. Open an active Voting Pool, review candidate manifestos, and select your choice.'),
                SizedBox(height: 7),
                Text('4. Confirm submission — your participation is recorded immediately while your vote stays secret.'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        ...faqs.asMap().entries.map(
              (entry) => VotexScrollReveal(
                delay: Duration(milliseconds: entry.key * 65),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ExpansionTile(
                      title: Text(entry.value.$1,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Text(entry.value.$2,
                              style: const TextStyle(color: VotexColors.secondaryText)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Citizen Helpdesk & Privacy Commitment',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                SizedBox(height: 8),
                Text('Support Email: support@votex.civic • Helpline: +92-51-9201100'),
                SizedBox(height: 8),
                Text(
                  'Your national ID is encrypted and never shared publicly. Your vote selection is strictly confidential and separated from your identity.',
                  style: TextStyle(fontSize: 13, color: VotexColors.secondaryText),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileTab(BuildContext context, VotexUserModel? user) {
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        VotexScrollReveal(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: VotexColors.heroGradient,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: VotexColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: VotexColors.royalCyanGradient,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        (user?.fullName ?? 'V')[0],
                        style: VotexTypography.display(
                          fontSize: 26,
                          color: VotexColors.deepObsidian,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user?.fullName ?? '',
                              style: Theme.of(context).textTheme.titleLarge),
                          Text(user?.email ?? '',
                              style: Theme.of(context).textTheme.bodyMedium),
                        ],
                      ),
                    ),
                    VotexStatusBadge.fromStatus(_verificationStatus),
                  ],
                ),
                const Divider(height: 28),
                _ProfileRow('National ID (CNIC)', user?.voterProfile?.cnicMasked ?? 'Protected'),
                _ProfileRow('Constituency', _constituency),
                _ProfileRow('Identity Status',
                    _verificationStatus == 'approved' ? 'NADRA Verified' : 'Under Review'),
                _ProfileRow('Voting Pass Status',
                    _evtFormatted >= 1.0 ? '1 Official Pass Active' : 'Used for Current Round'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.workspace_premium_outlined,
                    color: VotexColors.champagneGold),
                title: const Text('Apply as Election Candidate'),
                subtitle: const Text('Submit nomination for Election Commission approval'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _openCandidateNominationDialog,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: VotexColors.danger),
                title: const Text(
                  'Secure Sign Out',
                  style: TextStyle(color: VotexColors.danger, fontWeight: FontWeight.w600),
                ),
                onTap: _logout,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReadinessStep extends StatelessWidget {
  final String label;
  final bool done;
  const _ReadinessStep({required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          size: 18,
          color: done ? VotexColors.emerald : VotexColors.mutedText,
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: done ? FontWeight.w600 : FontWeight.w500,
              color: done ? VotexColors.primaryText : VotexColors.secondaryText,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final String label;
  final String value;
  const _ProfileRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Text(label,
                style: const TextStyle(color: VotexColors.secondaryText, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: VotexColors.primaryText),
            ),
          ),
        ],
      ),
    );
  }
}

/// Editorial Featured Election Card with turnout bar, candidate count & gradient accent.
class _FeaturedElectionCard extends StatelessWidget {
  final ElectionModel election;
  final VoidCallback onOpenDetails;
  final VoidCallback? onVoteNow;

  const _FeaturedElectionCard({
    required this.election,
    required this.onOpenDetails,
    this.onVoteNow,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (election.turnoutPercent / 100).clamp(0.05, 1.0);
    return VotexPressable(
      onTap: onOpenDetails,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: VotexColors.cardSheenGradient,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: election.status == 'active'
                ? VotexColors.neonCyan.withOpacity(0.36)
                : VotexColors.borderSubtle,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                VotexStatusBadge.fromStatus(election.status),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: VotexColors.electricViolet.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'ROUND ${election.currentRound}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: VotexColors.champagneGold,
                    ),
                  ),
                ),
                if (election.status == 'active')
                  VotexCountdownPill(targetTime: election.endTime),
              ],
            ),
            const SizedBox(height: 14),
            Text(election.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              election.constituency,
              style: const TextStyle(
                  color: VotexColors.neonCyan,
                  fontWeight: FontWeight.w600,
                  fontSize: 13),
            ),
            const SizedBox(height: 8),
            Text(
              election.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  'Participation Progress (${election.turnoutPercent.toStringAsFixed(0)}%)',
                  style: const TextStyle(fontSize: 11.5, color: VotexColors.secondaryText),
                ),
                Text(
                  '${election.candidates.length} Candidates • ${election.submittedBallots} Votes',
                  style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: VotexColors.primaryText),
                ),
              ],
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 7,
                color: VotexColors.midnightBlue,
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: progress,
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
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: onOpenDetails,
                  child: Text(election.viewerHasVoted ? 'View Status' : 'Details & Candidates'),
                ),
                if (onVoteNow != null)
                  VotexGradientButton(
                    label: 'Vote Now',
                    icon: Icons.how_to_vote_rounded,
                    onPressed: onVoteNow,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
