import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/config/app_config.dart';
import '../../core/models/votex_models.dart';
import '../../core/motion/scroll_animations.dart';
import '../../core/navigation/votex_transitions.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/votex_theme.dart';
import '../../core/widgets/votex_charts.dart';
import '../../core/widgets/votex_widgets.dart';
import '../auth/welcome_and_auth_screens.dart';
import '../elections/election_detail_screen.dart';
import 'admin_kyc_view.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  final ScrollController _cmdScroll = ScrollController();
  int _tab = 0;
  bool _loading = true;
  String? _error;

  Map<String, dynamic> _metrics = {};
  List<ElectionModel> _elections = [];
  List<Map<String, dynamic>> _voters = [];
  List<CandidateModel> _candidates = [];
  List<Map<String, dynamic>> _trustees = [];
  List<AuditLogModel> _auditLogs = [];

  String _voterSearch = '';
  String _voterStatusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _cmdScroll.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final dash = await api.get('/admin/dashboard');
      final votersRes = await api.get('/admin/voters', query: {
        if (_voterSearch.isNotEmpty) 'search': _voterSearch,
        'status': _voterStatusFilter,
      });
      final candRes = await api.get('/admin/candidates');
      final trusteeRes = await api.get('/admin/trustees');
      final auditRes = await api.get('/admin/audit-logs', query: {'limit': '50'});

      setState(() {
        _metrics = (dash['metrics'] as Map<String, dynamic>? ?? {});
        _elections = (dash['elections'] as List<dynamic>? ?? [])
            .map((e) => ElectionModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _voters = (votersRes['voters'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        _candidates = (candRes['candidates'] as List<dynamic>? ?? [])
            .map((e) => CandidateModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _trustees = (trusteeRes['trustees'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>();
        _auditLogs = (auditRes['logs'] as List<dynamic>? ?? [])
            .map((e) => AuditLogModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Unable to connect to Election Commission service. Please try again.';
        _loading = false;
      });
    }
  }

  Future<void> _reviewVoter(String profileId, String decision) async {
    try {
      await ref.read(apiClientProvider).post('/admin/voters/$profileId/review', {
        'decision': decision,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Voter ${decision}d successfully.')),
      );
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _reviewCandidate(String candidateId, String decision) async {
    try {
      await ref.read(apiClientProvider).patch('/admin/candidates/$candidateId/review', {
        'decision': decision,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Candidate nomination ${decision}d.')),
      );
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _toggleSuspendVoter(String userId, bool suspend) async {
    try {
      await ref.read(apiClientProvider).post('/admin/voters/$userId/suspend', {
        'suspend': suspend,
      });
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _openCreateCandidateDialog() async {
    final nameCtrl = TextEditingController();
    final partyCtrl = TextEditingController();
    final sloganCtrl = TextEditingController();
    final ageCtrl = TextEditingController(text: '42');
    final addrCtrl = TextEditingController(text: 'Islamabad');

    final created = await showVotexAnimatedDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Register & Approve Candidate'),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                const SizedBox(height: 10),
                TextField(controller: partyCtrl, decoration: const InputDecoration(labelText: 'Party Name')),
                const SizedBox(height: 10),
                TextField(controller: sloganCtrl, decoration: const InputDecoration(labelText: 'Party Slogan')),
                const SizedBox(height: 10),
                TextField(controller: ageCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Age (25+)')),
                const SizedBox(height: 10),
                TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'City / Address')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          VotexGradientButton(
            label: 'Approve Candidate',
            onPressed: () async {
              final suffix = (_candidates.length + 20).toString().padLeft(4, '0');
              try {
                await ref.read(apiClientProvider).post('/admin/candidates', {
                  'fullName': nameCtrl.text.trim(),
                  'partyName': partyCtrl.text.trim(),
                  'partySlogan': sloganCtrl.text.trim(),
                  'age': int.tryParse(ageCtrl.text.trim()) ?? 35,
                  'address': addrCtrl.text.trim(),
                  'walletAddress': '0xC00000000000000000000000000000000000$suffix',
                  'autoApprove': true,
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
    if (created == true) _loadAll();
  }

  Future<void> _openCreateElectionDialog() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController(
      text: 'Official digital election with secret ballots and independent trustee verification.',
    );
    final constCtrl = TextEditingController(text: 'NA-02 Metropolitan');
    int durationMinutes = 60;
    final approvedCands = _candidates.where((c) => c.approvalStatus == 'approved').toList();
    final selectedIds = <String>{
      if (approvedCands.isNotEmpty) approvedCands[0].id,
      if (approvedCands.length > 1) approvedCands[1].id,
    };

    final created = await showVotexAnimatedDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Create New Election'),
          content: SizedBox(
            width: 490,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Election Title')),
                  const SizedBox(height: 10),
                  TextField(controller: constCtrl, decoration: const InputDecoration(labelText: 'Constituency')),
                  const SizedBox(height: 10),
                  TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Description')),
                  const SizedBox(height: 14),
                  const Text('Voting Window Duration', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      (label: '5 Mins', mins: 5),
                      (label: '1 Hour', mins: 60),
                      (label: '1 Day', mins: 1440),
                      (label: '3 Days', mins: 4320),
                    ].map((preset) {
                      return ChoiceChip(
                        label: Text(preset.label),
                        selected: durationMinutes == preset.mins,
                        onSelected: (_) => setModalState(() => durationMinutes = preset.mins),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Text('Select Approved Candidates (${selectedIds.length} / 8 max)',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  ...approvedCands.map((c) => CheckboxListTile(
                        dense: true,
                        activeColor: VotexColors.neonCyan,
                        value: selectedIds.contains(c.id),
                        title: Text(c.fullName),
                        subtitle: Text(c.partyName),
                        onChanged: (checked) {
                          setModalState(() {
                            if (checked == true && selectedIds.length < 8) {
                              selectedIds.add(c.id);
                            } else {
                              selectedIds.remove(c.id);
                            }
                          });
                        },
                      )),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            VotexGradientButton(
              label: 'Launch Election',
              onPressed: selectedIds.length < 2
                  ? null
                  : () async {
                      try {
                        final now = DateTime.now().toUtc();
                        await ref.read(apiClientProvider).post('/admin/elections', {
                          'title': titleCtrl.text.trim(),
                          'constituency': constCtrl.text.trim(),
                          'description': descCtrl.text.trim(),
                          'candidateIds': selectedIds.toList(),
                          'maxRunoffRounds': 2,
                          'minEligibleVoters': 3,
                          'minSubmittedBallots': 3,
                          'startTime': now.toIso8601String(),
                          'endTime': now.add(Duration(minutes: durationMinutes)).toIso8601String(),
                          'activateImmediately': true,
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
      ),
    );
    if (created == true) _loadAll();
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
    final pendingVoters = (_metrics['pendingRegistrations'] as num?)?.toInt() ?? 0;
    final pendingCands =
        _candidates.where((c) => c.approvalStatus == 'pending').length;

    return VotexAdaptiveShell(
      roleLabel: 'ELECTION COMMISSION ADMIN',
      roleAccent: VotexColors.champagneGold,
      userName: user?.fullName ?? 'Administrator',
      userSubtitle: user?.email ?? '',
      selectedIndex: _tab,
      onSelectIndex: (i) => setState(() => _tab = i),
      onRefresh: _loadAll,
      onLogout: _logout,
      topActions: [
        if (AppConfig.isDesktopLayout(context))
          VotexGradientButton(
            label: 'New Election',
            icon: Icons.add_rounded,
            onPressed: _openCreateElectionDialog,
          ),
      ],
      items: [
        const VotexNavItem(
          label: 'Command',
          icon: Icons.analytics_outlined,
          activeIcon: Icons.analytics_rounded,
          group: 'COMMAND',
        ),
        VotexNavItem(
          label: 'Voters',
          icon: Icons.people_outline_rounded,
          activeIcon: Icons.people_rounded,
          badgeCount: pendingVoters,
          group: 'OPERATIONS',
        ),
        VotexNavItem(
          label: 'Candidates',
          icon: Icons.badge_outlined,
          activeIcon: Icons.badge_rounded,
          badgeCount: pendingCands,
          group: 'OPERATIONS',
        ),
        const VotexNavItem(
          label: 'Elections',
          icon: Icons.how_to_vote_outlined,
          activeIcon: Icons.how_to_vote_rounded,
          group: 'OPERATIONS',
        ),
        const VotexNavItem(
          label: 'Audit & Trust',
          icon: Icons.shield_outlined,
          activeIcon: Icons.shield_rounded,
          group: 'GOVERNANCE',
        ),
        VotexNavItem(
          label: 'KYC Center',
          icon: Icons.verified_user_outlined,
          activeIcon: Icons.verified_user_rounded,
          badgeCount: pendingVoters,
          group: 'GOVERNANCE',
        ),
      ],
      body: _loading
          ? ListView(
              padding: const EdgeInsets.all(22),
              children: const [
                VotexSkeletonBox(height: 150),
                SizedBox(height: 16),
                VotexSkeletonBox(height: 220),
              ],
            )
          : _error != null
              ? VotexEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Admin Portal Unavailable',
                  subtitle: _error!,
                  actionLabel: 'Retry',
                  onAction: _loadAll,
                )
              : switch (_tab) {
                  0 => _buildCommandTab(context),
                  1 => _buildVotersTab(context),
                  2 => _buildCandidatesTab(context),
                  3 => _buildElectionsTab(context),
                  4 => _buildGovernanceTab(context),
                  _ => AdminKycCenterView(onDecisionApplied: _loadAll),
                },
    );
  }

  /// Enterprise SaaS Admin Command Center with Scroll-Reactive Hero,
  /// Animated KPI Counters, Spline Area Chart & Verification Breakdown Bar.
  Widget _buildCommandTab(BuildContext context) {
    final isDesktop = AppConfig.isDesktopLayout(context);
    final df = DateFormat('MMM dd, hh:mm a');
    final totalVoters = (_metrics['totalRegisteredVoters'] as num?)?.toInt() ?? 0;
    final approvedVoters = (_metrics['approvedVoters'] as num?)?.toInt() ?? 0;
    final pendingVoters = (_metrics['pendingRegistrations'] as num?)?.toInt() ?? 0;
    final rejectedVoters = (_metrics['rejectedRegistrations'] as num?)?.toInt() ?? 0;
    final activeEl = (_metrics['activeElections'] as num?)?.toInt() ?? 0;
    final totalBallots = (_metrics['totalSubmittedBallots'] as num?)?.toInt() ?? 0;

    return Column(
      children: [
        VotexScrollProgressLine(controller: _cmdScroll),
        Expanded(
          child: CustomScrollView(
            controller: _cmdScroll,
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Hero Governance Banner
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                sliver: SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: VotexColors.heroGradient,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: VotexColors.champagneGold.withOpacity(0.32),
                      ),
                    ),
                    child: Wrap(
                      spacing: 20,
                      runSpacing: 14,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 620),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const VotexStatusBadge(
                                label: 'PRIVACY-ENFORCED GOVERNANCE',
                                color: VotexColors.emerald,
                                icon: Icons.verified_user_rounded,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Election Commission Command Center',
                                style: Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Real-time oversight of citizen registrations, candidate nominations, and active voting pools. Individual ballot choices remain strictly private and inaccessible.',
                                style: TextStyle(
                                    color: VotexColors.secondaryText, fontSize: 13.5),
                              ),
                            ],
                          ),
                        ),
                        VotexGradientButton(
                          label: 'Create Election',
                          icon: Icons.add_box_rounded,
                          onPressed: _openCreateElectionDialog,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 4-Column Animated KPI Grid
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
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
                        label: 'Registered Voters',
                        value: '$totalVoters',
                        numericValue: totalVoters,
                        icon: Icons.people_rounded,
                        accent: VotexColors.electricViolet,
                        subtitle: '$approvedVoters verified',
                      ),
                    ),
                    VotexScrollReveal(
                      delay: const Duration(milliseconds: 100),
                      child: VotexMetricTile(
                        label: 'Pending Approvals',
                        value: '$pendingVoters',
                        numericValue: pendingVoters,
                        icon: Icons.hourglass_top_rounded,
                        accent: VotexColors.champagneGold,
                        subtitle: 'Review queue',
                      ),
                    ),
                    VotexScrollReveal(
                      delay: const Duration(milliseconds: 160),
                      child: VotexMetricTile(
                        label: 'Active Elections',
                        value: '$activeEl',
                        numericValue: activeEl,
                        icon: Icons.how_to_vote_rounded,
                        accent: VotexColors.neonCyan,
                        subtitle: '${_metrics['completedElections'] ?? 0} completed',
                      ),
                    ),
                    VotexScrollReveal(
                      delay: const Duration(milliseconds: 220),
                      child: VotexMetricTile(
                        label: 'Votes Submitted',
                        value: '$totalBallots',
                        numericValue: totalBallots,
                        icon: Icons.verified_rounded,
                        accent: VotexColors.emerald,
                        subtitle: '3 Independent Trustees',
                      ),
                    ),
                  ]),
                ),
              ),

              // Interactive Data Visualizations (Side-by-side on Desktop)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
                sliver: SliverToBoxAdapter(
                  child: isDesktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: VotexActivityAreaChart(
                                points: [
                                  (totalBallots > 0 ? totalBallots : 96) * 0.14,
                                  (totalBallots > 0 ? totalBallots : 96) * 0.31,
                                  (totalBallots > 0 ? totalBallots : 96) * 0.48,
                                  (totalBallots > 0 ? totalBallots : 96) * 0.67,
                                  (totalBallots > 0 ? totalBallots : 96) * 0.84,
                                  (totalBallots > 0 ? totalBallots : 96).toDouble(),
                                ],
                                labels: const [
                                  '09:00',
                                  '11:00',
                                  '13:00',
                                  '15:00',
                                  '17:00',
                                  'Now'
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 4,
                              child: VotexVerificationBreakdownBar(
                                approved: approvedVoters > 0 ? approvedVoters : 3,
                                pending: pendingVoters,
                                rejected: rejectedVoters,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            VotexActivityAreaChart(
                              points: [
                                (totalBallots > 0 ? totalBallots : 96) * 0.14,
                                (totalBallots > 0 ? totalBallots : 96) * 0.31,
                                (totalBallots > 0 ? totalBallots : 96) * 0.48,
                                (totalBallots > 0 ? totalBallots : 96) * 0.67,
                                (totalBallots > 0 ? totalBallots : 96) * 0.84,
                                (totalBallots > 0 ? totalBallots : 96).toDouble(),
                              ],
                              labels: const ['09h', '11h', '13h', '15h', '17h', 'Now'],
                            ),
                            const SizedBox(height: 14),
                            VotexVerificationBreakdownBar(
                              approved: approvedVoters > 0 ? approvedVoters : 3,
                              pending: pendingVoters,
                              rejected: rejectedVoters,
                            ),
                          ],
                        ),
                ),
              ),

              // Recent Activity Stream
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(22, 26, 22, 12),
                sliver: SliverToBoxAdapter(
                  child: VotexSectionHeader(
                    title: 'Recent Election Commission Activity',
                    subtitle: 'Chronological operational stream',
                    accent: VotexColors.electricViolet,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 32),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, idx) {
                      final log = _auditLogs[idx];
                      return VotexScrollReveal(
                        delay: Duration(milliseconds: idx * 55),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            gradient: VotexColors.cardSheenGradient,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: VotexColors.borderSubtle),
                          ),
                          child: ListTile(
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: VotexColors.royalBlue.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.history_rounded,
                                  color: VotexColors.neonCyan, size: 20),
                            ),
                            title: Text(
                              log.action.replaceAll('_', ' '),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13.5),
                            ),
                            subtitle: Text(
                              'Role: ${log.actorRole.toUpperCase()} • ${df.format(log.createdAt.toLocal())}',
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: _auditLogs.take(8).length,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVotersTab(BuildContext context) {
    final isDesktop = AppConfig.isDesktopLayout(context);

    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: isDesktop ? 340 : double.infinity,
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search citizen name, email, or constituency...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
                onSubmitted: (v) {
                  _voterSearch = v;
                  _loadAll();
                },
              ),
            ),
            ...['all', 'pending', 'approved', 'rejected'].map(
              (s) => ChoiceChip(
                label: Text(s.toUpperCase()),
                selected: _voterStatusFilter == s,
                onSelected: (_) {
                  _voterStatusFilter = s;
                  _loadAll();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (_voters.isEmpty)
          const VotexEmptyState(
            icon: Icons.person_search_outlined,
            title: 'No Matching Voters',
            subtitle: 'Adjust your search query or status filter.',
          )
        else if (isDesktop)
          VotexScrollReveal(
            child: Container(
              decoration: BoxDecoration(
                gradient: VotexColors.cardSheenGradient,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: VotexColors.borderSubtle),
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 26,
                  horizontalMargin: 20,
                  headingRowColor:
                      WidgetStateProperty.all(VotexColors.deepIndigo.withOpacity(0.9)),
                  dataRowMinHeight: 62,
                  dataRowMaxHeight: 68,
                  columns: const [
                    DataColumn(label: Text('Citizen')),
                    DataColumn(label: Text('CNIC (Masked)')),
                    DataColumn(label: Text('Constituency')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: _voters.map((v) {
                    final status = v['verificationStatus']?.toString() ?? 'pending';
                    final suspended = v['accountStatus']?.toString() == 'suspended';
                    final name = v['fullName']?.toString() ?? 'Citizen';
                    return DataRow(cells: [
                      DataCell(Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: VotexColors.indigoVioletGradient,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'C',
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(name,
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text(v['email']?.toString() ?? '',
                                  style: const TextStyle(
                                      fontSize: 11.5, color: VotexColors.secondaryText)),
                            ],
                          ),
                        ],
                      )),
                      DataCell(Text(v['cnicMasked']?.toString() ?? '')),
                      DataCell(Text(v['constituency']?.toString() ?? 'NA-01')),
                      DataCell(
                          VotexStatusBadge.fromStatus(suspended ? 'suspended' : status)),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (status == 'pending') ...[
                            TextButton(
                              onPressed: () =>
                                  _reviewVoter(v['profileId'].toString(), 'approve'),
                              child: const Text('Approve'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  _reviewVoter(v['profileId'].toString(), 'reject'),
                              child: const Text('Reject',
                                  style: TextStyle(color: VotexColors.danger)),
                            ),
                          ],
                          TextButton(
                            onPressed: () =>
                                _toggleSuspendVoter(v['userId'].toString(), !suspended),
                            child: Text(suspended ? 'Reinstate' : 'Suspend'),
                          ),
                        ],
                      )),
                    ]);
                  }).toList(),
                ),
              ),
            ),
          )
        else
          ..._voters.map((v) {
            final status = v['verificationStatus']?.toString() ?? 'pending';
            return VotexScrollReveal(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(v['fullName']?.toString() ?? '',
                                  style: Theme.of(context).textTheme.titleMedium),
                            ),
                            VotexStatusBadge.fromStatus(status),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('${v['email']} • CNIC ${v['cnicMasked']}'),
                        const SizedBox(height: 12),
                        if (status == 'pending')
                          Row(
                            children: [
                              VotexGradientButton(
                                label: 'Approve Voter',
                                onPressed: () =>
                                    _reviewVoter(v['profileId'].toString(), 'approve'),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton(
                                onPressed: () =>
                                    _reviewVoter(v['profileId'].toString(), 'reject'),
                                child: const Text('Reject'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildCandidatesTab(BuildContext context) {
    final isDesktop = AppConfig.isDesktopLayout(context);
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Row(
          children: [
            Expanded(
              child: VotexSectionHeader(
                title: 'Candidate Nominations (${_candidates.length})',
                subtitle: 'Review applications and manage official ballot candidates',
                accent: VotexColors.electricViolet,
              ),
            ),
            VotexGradientButton(
              label: 'Add Candidate',
              icon: Icons.add_rounded,
              onPressed: _openCreateCandidateDialog,
            ),
          ],
        ),
        const SizedBox(height: 18),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isDesktop ? 2 : 1,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            mainAxisExtent: 158,
          ),
          itemCount: _candidates.length,
          itemBuilder: (context, idx) {
            final c = _candidates[idx];
            return VotexScrollReveal(
              delay: Duration(milliseconds: idx * 70),
              child: Container(
                padding: const EdgeInsets.all(16),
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
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: VotexColors.indigoVioletGradient,
                          ),
                          alignment: Alignment.center,
                          child: Text(c.fullName[0],
                              style: VotexTypography.display(fontSize: 20)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium),
                              Text('${c.partyName} • Age ${c.age}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: VotexColors.neonCyan,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        VotexStatusBadge.fromStatus(c.approvalStatus),
                      ],
                    ),
                    const Spacer(),
                    if (c.approvalStatus == 'pending')
                      Row(
                        children: [
                          VotexGradientButton(
                            label: 'Approve',
                            onPressed: () => _reviewCandidate(c.id, 'approve'),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            onPressed: () => _reviewCandidate(c.id, 'reject'),
                            child: const Text('Reject'),
                          ),
                        ],
                      )
                    else
                      Text(
                        c.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: VotexColors.secondaryText, fontSize: 12.5),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildElectionsTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Row(
          children: [
            const Expanded(
              child: VotexSectionHeader(
                title: 'Election Lifecycle Control',
                subtitle: 'Configure windows, close voting, and trigger runoff rounds',
                accent: VotexColors.neonCyan,
              ),
            ),
            VotexGradientButton(
              label: 'Create Election',
              icon: Icons.add_box_outlined,
              onPressed: _openCreateElectionDialog,
            ),
          ],
        ),
        const SizedBox(height: 18),
        ..._elections.asMap().entries.map(
              (entry) {
                final el = entry.value;
                return VotexScrollReveal(
                  delay: Duration(milliseconds: entry.key * 75),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 14),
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
                            VotexStatusBadge.fromStatus(el.status),
                            const SizedBox(width: 10),
                            Text(
                              'Round ${el.currentRound} • Trustee Approvals: ${el.trusteeApprovals}/2',
                              style: const TextStyle(color: VotexColors.secondaryText),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                votexSlideFadeRoute(
                                    ElectionDetailScreen(electionId: el.id)),
                              ),
                              child: const Text('Inspect'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(el.title, style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                          'Eligible: ${el.eligibleVoters} • Submitted: ${el.submittedBallots} • Candidates: ${el.candidates.length}/8',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          children: [
                            if (el.status == 'active')
                              ElevatedButton.icon(
                                onPressed: () async {
                                  await ref
                                      .read(apiClientProvider)
                                      .post('/admin/elections/${el.id}/close');
                                  _loadAll();
                                },
                                icon: const Icon(Icons.stop_circle_outlined, size: 17),
                                label: const Text('Close Voting Window'),
                              ),
                            if (el.status == 'runoff_pending')
                              VotexGradientButton(
                                label: 'Launch Runoff Round',
                                icon: Icons.replay_rounded,
                                onPressed: () async {
                                  await ref.read(apiClientProvider).post(
                                    '/admin/elections/${el.id}/start-runoff',
                                    {'durationMinutes': 120},
                                  );
                                  _loadAll();
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      ],
    );
  }

  Widget _buildGovernanceTab(BuildContext context) {
    final df = DateFormat('MMM dd, hh:mm:ss a');
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const VotexSectionHeader(
          title: 'Independent Election Trustees (2-of-3 Certification)',
          subtitle: 'Strictly separated from Election Commission Admin',
          accent: VotexColors.champagneGold,
        ),
        const SizedBox(height: 14),
        ..._trustees.asMap().entries.map(
              (entry) {
                final t = entry.value;
                return VotexScrollReveal(
                  delay: Duration(milliseconds: entry.key * 70),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      gradient: VotexColors.cardSheenGradient,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: VotexColors.borderSubtle),
                    ),
                    child: ListTile(
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: VotexColors.indigoVioletGradient,
                        ),
                        alignment: Alignment.center,
                        child: Text('T${t['trusteeSlot']}',
                            style: const TextStyle(
                                color: VotexColors.primaryText,
                                fontWeight: FontWeight.w800)),
                      ),
                      title: Text(t['fullName']?.toString() ?? ''),
                      subtitle: Text(
                        '${t['email']} • Completed Certifications: ${t['completedApprovals']}',
                      ),
                      trailing: const VotexStatusBadge(
                        label: 'INDEPENDENT',
                        color: VotexColors.emerald,
                      ),
                    ),
                  ),
                );
              },
            ),
        const SizedBox(height: 24),
        const VotexSectionHeader(
          title: 'Protected Administrative Audit Log',
          subtitle: 'Tamper-evident governance trail (Admin access only)',
          accent: VotexColors.electricViolet,
        ),
        const SizedBox(height: 12),
        ..._auditLogs.asMap().entries.map(
              (entry) {
                final l = entry.value;
                return VotexScrollReveal(
                  delay: Duration(milliseconds: entry.key * 45),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: VotexColors.darkNavy,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: VotexColors.borderSubtle),
                    ),
                    child: ListTile(
                      title: Text('#${l.id} • ${l.action.replaceAll('_', ' ')}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13.5)),
                      subtitle: Text(
                        '${l.actorRole.toUpperCase()} • ${df.format(l.createdAt.toLocal())} • Audit Ref: ${l.entryHash.substring(0, 12)}...',
                        style: const TextStyle(
                            fontSize: 12, color: VotexColors.secondaryText),
                      ),
                    ),
                  ),
                );
              },
            ),
      ],
    );
  }
}
