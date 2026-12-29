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
import '../voting/voting_booth_screen.dart';

class ElectionDetailScreen extends ConsumerStatefulWidget {
  final String electionId;
  const ElectionDetailScreen({super.key, required this.electionId});

  @override
  ConsumerState<ElectionDetailScreen> createState() => _ElectionDetailScreenState();
}

class _ElectionDetailScreenState extends ConsumerState<ElectionDetailScreen> {
  final ScrollController _scroll = ScrollController();
  ElectionModel? _election;
  bool _loading = true;
  String? _error;
  int? _selectedRoundFilter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/elections/${widget.electionId}');
      setState(() {
        _election = ElectionModel.fromJson(res['election'] as Map<String, dynamic>);
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Unable to load election details right now. Please try again.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;

    return Scaffold(
      backgroundColor: VotexColors.deepObsidian,
      appBar: AppBar(
        backgroundColor: VotexColors.deepObsidian.withOpacity(0.92),
        title: const Text('Election Overview'),
        actions: [
          IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, color: VotexColors.neonCyan)),
        ],
      ),
      body: VotexAmbientBackdrop(
        scrollController: _scroll,
        child: _loading
            ? ListView(
                padding: const EdgeInsets.all(22),
                children: const [
                  VotexSkeletonBox(height: 185),
                  SizedBox(height: 16),
                  VotexSkeletonBox(height: 150),
                  SizedBox(height: 16),
                  VotexSkeletonBox(height: 240),
                ],
              )
            : _error != null
                ? VotexEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Unable to Load Election',
                    subtitle: _error!,
                    actionLabel: 'Retry',
                    onAction: _load,
                  )
                : Column(
                    children: [
                      VotexScrollProgressLine(controller: _scroll),
                      Expanded(child: _buildContent(context, _election!, user)),
                    ],
                  ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, ElectionModel el, VotexUserModel? user) {
    final isDesktop = AppConfig.isDesktopLayout(context);
    final df = DateFormat('MMM dd, yyyy • hh:mm a');
    final canVote = user?.role == 'voter' &&
        el.status == 'active' &&
        el.viewerIsEligible &&
        !el.viewerHasVoted;

    final visibleResults = _selectedRoundFilter == null
        ? el.results
        : el.results.where((r) => r.roundNumber == _selectedRoundFilter).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1020),
        child: CustomScrollView(
          controller: _scroll,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Hero Banner
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    gradient: VotexColors.heroGradient,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: VotexColors.electricViolet.withOpacity(0.4),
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
                          VotexStatusBadge.fromStatus(el.status),
                          VotexStatusBadge(
                            label: 'ROUND ${el.currentRound}',
                            color: VotexColors.champagneGold,
                          ),
                          Text(
                            el.constituency,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: VotexColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(el.title, style: Theme.of(context).textTheme.displaySmall),
                      const SizedBox(height: 8),
                      Text(el.description, style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (el.status == 'active') VotexCountdownPill(targetTime: el.endTime),
                          if (canVote)
                            VotexGradientButton(
                              label: 'Enter Official Voting Pool',
                              icon: Icons.how_to_vote_rounded,
                              onPressed: () async {
                                await Navigator.of(context).push(
                                  votexScaleRevealRoute(VotingBoothScreen(election: el)),
                                );
                                _load();
                              },
                            ),
                          if (el.viewerHasVoted)
                            const VotexStatusBadge(
                              label: 'VOTE RECORDED • PARTICIPATION VERIFIED',
                              color: VotexColors.emerald,
                              icon: Icons.check_circle_rounded,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Turnout Ring & Schedule Panel
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              sliver: SliverToBoxAdapter(
                child: VotexScrollReveal(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: VotexColors.cardSheenGradient,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: VotexColors.borderSubtle),
                    ),
                    child: Wrap(
                      spacing: 30,
                      runSpacing: 20,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        VotexTurnoutRing(percentage: el.turnoutPercent, label: 'Turnout'),
                        SizedBox(
                          width: 340,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Election Schedule & Participation',
                                  style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 12),
                              _InfoRow('Voting Opens', df.format(el.startTime.toLocal())),
                              _InfoRow('Voting Closes', df.format(el.endTime.toLocal())),
                              _InfoRow('Eligible Voters', '${el.eligibleVoters}'),
                              _InfoRow('Votes Submitted', '${el.submittedBallots}'),
                              _InfoRow('Trustee Verification',
                                  '${el.trusteeApprovals} of 2 Required Approvals'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Official Certified Results
            if (el.results.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                sliver: SliverToBoxAdapter(
                  child: VotexScrollReveal(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: VotexColors.cardSheenGradient,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: VotexColors.neonCyan.withOpacity(0.32),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const VotexSectionHeader(
                            title: 'Official Certified Election Results',
                            subtitle: 'Jointly verified by independent election trustees',
                            accent: VotexColors.neonCyan,
                          ),
                          const SizedBox(height: 14),
                          if (el.results.length > 1)
                            Wrap(
                              spacing: 8,
                              children: [
                                ChoiceChip(
                                  label: const Text('All Rounds'),
                                  selected: _selectedRoundFilter == null,
                                  onSelected: (_) =>
                                      setState(() => _selectedRoundFilter = null),
                                ),
                                ...el.results.map(
                                  (r) => ChoiceChip(
                                    label: Text('Round ${r.roundNumber}'),
                                    selected: _selectedRoundFilter == r.roundNumber,
                                    onSelected: (_) => setState(
                                        () => _selectedRoundFilter = r.roundNumber),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 14),
                          ...visibleResults.map((r) => Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 6,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Text('Round ${r.roundNumber}',
                                          style: Theme.of(context).textTheme.titleMedium),
                                      VotexStatusBadge(
                                        label: r.declaredVoid
                                            ? 'DECLARED VOID'
                                            : r.isTie
                                                ? 'TIE — RUNOFF REQUIRED'
                                                : 'WINNER: ${r.winnerName ?? ''}',
                                        color: r.declaredVoid
                                            ? VotexColors.danger
                                            : r.isTie
                                                ? VotexColors.champagneGold
                                                : VotexColors.emerald,
                                        icon: r.declaredVoid
                                            ? Icons.gavel_rounded
                                            : Icons.emoji_events_rounded,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  VotexCandidateBarChart(
                                    tallies: r.candidateTallies,
                                    winnerCandidateId: r.winnerCandidateId,
                                  ),
                                ],
                              )),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            // Approved Candidates Portrait Grid
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 12),
              sliver: SliverToBoxAdapter(
                child: VotexSectionHeader(
                  title: 'Approved Candidates (${el.candidates.length})',
                  subtitle: 'Select any candidate card to inspect full profile and manifesto',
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
                  (context, idx) {
                    final c = el.candidates[idx];
                    return VotexScrollReveal(
                      delay: Duration(milliseconds: idx * 70),
                      child: VotexCandidatePortraitCard(
                        candidate: c,
                        colorIndex: idx,
                        onTap: () => Navigator.of(context).push(
                          votexScaleRevealRoute(CandidateProfileScreen(candidate: c)),
                        ),
                      ),
                    );
                  },
                  childCount: el.candidates.length,
                ),
              ),
            ),

            // Election Guidelines Card
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(22, 22, 22, 34),
              sliver: SliverToBoxAdapter(
                child: VotexScrollReveal(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Official Election Rules',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          SizedBox(height: 10),
                          Text(
                            '• Each verified citizen receives one single-use voting pass per round.\n'
                            '• Maximum 8 approved candidates compete per round.\n'
                            '• Your vote choice is kept strictly private and never shared.\n'
                            '• Official results publish only after independent trustees jointly certify the tally.\n'
                            '• Ties advance automatically to a runoff round between tied candidates.',
                            style: TextStyle(
                                color: VotexColors.secondaryText, height: 1.55),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String k;
  final String v;
  const _InfoRow(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(k,
                style: const TextStyle(color: VotexColors.secondaryText, fontSize: 13)),
          ),
          Expanded(
            child: Text(v,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: VotexColors.primaryText)),
          ),
        ],
      ),
    );
  }
}

class CandidateProfileScreen extends StatelessWidget {
  final CandidateModel candidate;
  const CandidateProfileScreen({super.key, required this.candidate});

  @override
  Widget build(BuildContext context) {
    final initials = candidate.fullName
        .split(' ')
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();

    return Scaffold(
      backgroundColor: VotexColors.deepObsidian,
      appBar: AppBar(title: const Text('Candidate Profile')),
      body: VotexAmbientBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(22),
              children: [
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    gradient: VotexColors.heroGradient,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: VotexColors.electricViolet.withOpacity(0.45),
                    ),
                  ),
                  child: Column(
                    children: [
                      Hero(
                        tag: 'cand-${candidate.id}',
                        child: Container(
                          width: 104,
                          height: 104,
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: VotexColors.primaryCtaGradient,
                          ),
                          child: Container(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: VotexColors.midnightBlue,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              initials.isEmpty ? 'C' : initials,
                              style: VotexTypography.display(fontSize: 38),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(candidate.fullName,
                          style: Theme.of(context).textTheme.displaySmall),
                      const SizedBox(height: 6),
                      Text(
                        candidate.partyName,
                        style: const TextStyle(
                          color: VotexColors.neonCyan,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      VotexStatusBadge.fromStatus(candidate.approvalStatus),
                      if (candidate.partySlogan.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 11),
                          decoration: BoxDecoration(
                            color: VotexColors.champagneGold.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: VotexColors.champagneGold.withOpacity(0.35)),
                          ),
                          child: Text(
                            '"${candidate.partySlogan}"',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontStyle: FontStyle.italic,
                              color: VotexColors.champagneGold,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                VotexScrollReveal(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Verified Candidate Particulars',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 14),
                          _InfoRow('Age', '${candidate.age} years'),
                          _InfoRow('Location', candidate.address),
                          _InfoRow(
                            'Qualifications',
                            candidate.qualifications.isEmpty
                                ? 'Election Commission Verified'
                                : candidate.qualifications,
                          ),
                          const Divider(height: 28),
                          Text('Campaign Manifesto & Vision',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 10),
                          Text(
                            candidate.manifesto.isEmpty
                                ? 'Approved official manifesto registered with the Election Commission.'
                                : candidate.manifesto,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
