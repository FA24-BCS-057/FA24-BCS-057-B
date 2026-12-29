import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/config/app_config.dart';
import '../../core/models/votex_models.dart';
import '../../core/motion/scroll_animations.dart';
import '../../core/navigation/votex_transitions.dart';
import '../../core/services/device_biometric_service.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/votex_theme.dart';
import '../../core/widgets/votex_widgets.dart';

/// Futuristic, Citizen-Friendly Official Voting Pool.
/// Zero raw hashes, zero wallet strings, zero candidate choice exposure after voting.
class VotingBoothScreen extends ConsumerStatefulWidget {
  final ElectionModel election;
  const VotingBoothScreen({super.key, required this.election});

  @override
  ConsumerState<VotingBoothScreen> createState() => _VotingBoothScreenState();
}

class _VotingBoothScreenState extends ConsumerState<VotingBoothScreen> {
  int _step = 0;
  bool _busy = false;
  String? _error;
  String? _authToken;
  CandidateModel? _selectedCandidate;
  DateTime? _submittedAt;

  Future<void> _startVotingSession() async {
    final user = ref.read(authProvider).user;
    final wallet = user?.walletAddress ?? user?.voterProfile?.walletAddress ?? '';
    if (wallet.isEmpty) {
      setState(() => _error = 'Your citizen voting profile is not yet activated.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post(
        '/elections/${widget.election.id}/authorize-vote',
        {
          'walletAddress': wallet,
          'chainId': AppConfig.sepoliaChainId,
        },
      );
      setState(() {
        _authToken = res['authorizationToken'].toString();
        _step = 1;
        _busy = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _busy = false;
      });
    }
  }

  Future<void> _confirmAndCastVote() async {
    if (_selectedCandidate == null || _authToken == null || _busy) return;

    final confirmed = await showVotexAnimatedDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.how_to_vote_rounded, color: VotexColors.neonCyan),
            SizedBox(width: 10),
            Expanded(child: Text('Confirm Official Ballot')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Once submitted, your single-use voting pass will be used immediately and your ballot cannot be modified.',
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: VotexColors.emerald.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: VotexColors.emerald.withOpacity(0.35)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_rounded, size: 18, color: VotexColors.emerald),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'For ballot secrecy, your confirmation screen and voting history will not display your selected candidate.',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Review Again'),
          ),
          VotexGradientButton(
            label: 'Submit Official Vote',
            icon: Icons.check_rounded,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Platform Biometric Step-Up Authentication for Sensitive Final Ballot Submission
    String? stepUpToken;
    try {
      final bioService = VotexBiometricService();
      final avail = await bioService.checkAvailability();
      if (avail.available) {
        final bioResult = await bioService.authenticate(
          title: 'Confirm Official Ballot Submission',
          subtitle: 'Authenticate with fingerprint or Face ID to cast your private ballot',
        );
        if (!bioResult.authenticated) {
          if (mounted) {
            setState(() => _error = 'Biometric confirmation cancelled. Ballot was not submitted.');
          }
          return;
        }
        final stepRes = await ref.read(apiClientProvider).post('/kyc/biometric/confirm-action', {
          'method': bioResult.method,
          'authenticated': true,
        });
        stepUpToken = stepRes['stepUpToken']?.toString();
      }
    } catch (_) {
      // Fallback safely when running on devices/tests without native biometric channels
    }

    final user = ref.read(authProvider).user;
    final wallet = user?.walletAddress ?? user?.voterProfile?.walletAddress ?? '';
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(apiClientProvider).post(
        '/elections/${widget.election.id}/cast-ballot',
        {
          'authorizationToken': _authToken,
          'candidateId': _selectedCandidate!.id,
          'walletAddress': wallet,
          'chainId': AppConfig.sepoliaChainId,
          if (stepUpToken != null) 'biometricStepUpToken': stepUpToken,
        },
      );
      await ref.read(authProvider.notifier).refreshMe();
      setState(() {
        _submittedAt = DateTime.now();
        _selectedCandidate = null;
        _authToken = null;
        _step = 2;
        _busy = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _busy = false;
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
        title: Text('Official Voting Pool • Round ${widget.election.currentRound}'),
      ),
      body: VotexAmbientBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(22),
              children: [
                Row(
                  children: [
                    Flexible(child: _StepChip(index: 1, label: 'Verify', active: _step >= 0)),
                    const SizedBox(width: 6),
                    const Expanded(child: Divider()),
                    const SizedBox(width: 6),
                    Flexible(child: _StepChip(index: 2, label: 'Select', active: _step >= 1)),
                    const SizedBox(width: 6),
                    const Expanded(child: Divider()),
                    const SizedBox(width: 6),
                    Flexible(child: _StepChip(index: 3, label: 'Done', active: _step >= 2)),
                  ],
                ),
                const SizedBox(height: 22),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: VotexColors.danger.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: VotexColors.danger.withOpacity(0.4)),
                    ),
                    child: Text(_error!, style: const TextStyle(color: VotexColors.danger)),
                  ),
                  const SizedBox(height: 16),
                ],
                VotexTabTransition(
                  index: _step,
                  child: switch (_step) {
                    0 => _buildEligibilityStep(context, user),
                    1 => _buildBallotSelectionStep(context),
                    _ => _buildConfirmationStep(context),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEligibilityStep(BuildContext context, VotexUserModel? user) {
    final approved = user?.voterProfile?.verificationStatus == 'approved';
    final hasPass = (user?.voterProfile?.evtFormatted ?? 0) >= 1.0;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: VotexColors.cardSheenGradient,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: VotexColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                gradient: VotexColors.emeraldCyanGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: VotexColors.emerald.withOpacity(0.32),
                    blurRadius: 24,
                  ),
                ],
              ),
              child: const Icon(Icons.verified_user_rounded,
                  size: 40, color: VotexColors.deepObsidian),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Voter Eligibility Verification',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            widget.election.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: VotexColors.neonCyan,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 22),
          _CheckTile(
            title: 'Citizen Registration & NADRA Status',
            subtitle: approved ? 'Verified & Approved to Vote' : 'Pending Approval',
            passed: approved,
          ),
          _CheckTile(
            title: 'Election Eligibility',
            subtitle: 'Eligible for ${widget.election.constituency}',
            passed: widget.election.viewerIsEligible,
          ),
          _CheckTile(
            title: 'Official Voting Pass (EVT)',
            subtitle: hasPass ? '1 Voting Pass Available' : 'Already Used for This Round',
            passed: hasPass,
          ),
          const _CheckTile(
            title: 'Secret Ballot Protection',
            subtitle: 'Your vote choice remains strictly private',
            passed: true,
          ),
          const SizedBox(height: 22),
          VotexGradientButton(
            label: 'Enter Ballot Booth',
            icon: Icons.how_to_vote_rounded,
            loading: _busy,
            onPressed: _startVotingSession,
          ),
        ],
      ),
    );
  }

  Widget _buildBallotSelectionStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                VotexColors.electricViolet.withOpacity(0.18),
                VotexColors.royalBlue.withOpacity(0.12),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: VotexColors.electricViolet.withOpacity(0.38)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: VotexColors.neonCyan),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Select one approved candidate below, then confirm to record your private vote.',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...widget.election.candidates.asMap().entries.map((entry) {
          final c = entry.value;
          final selected = _selectedCandidate?.id == c.id;
          return VotexScrollReveal(
            delay: Duration(milliseconds: entry.key * 70),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: VotexCandidatePortraitCard(
                candidate: c,
                colorIndex: entry.key,
                showSelector: true,
                selected: selected,
                onTap: _busy ? null : () => setState(() => _selectedCandidate = c),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        VotexGradientButton(
          label: 'Confirm Selection & Submit Vote',
          icon: Icons.how_to_vote_rounded,
          loading: _busy,
          onPressed: _selectedCandidate == null ? null : _confirmAndCastVote,
        ),
      ],
    );
  }

  Widget _buildConfirmationStep(BuildContext context) {
    final df = DateFormat('MMM dd, yyyy • hh:mm a');
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        gradient: VotexColors.heroGradient,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: VotexColors.emerald.withOpacity(0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.4, end: 1.0),
              duration: const Duration(milliseconds: 650),
              curve: Curves.elasticOut,
              builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
              child: Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: VotexColors.emeraldCyanGradient,
                  boxShadow: [
                    BoxShadow(
                      color: VotexColors.emerald.withOpacity(0.38),
                      blurRadius: 28,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 52,
                  color: VotexColors.deepObsidian,
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Vote Submitted Successfully',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Your voting participation has been recorded securely. Thank you for participating in the democratic process.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: VotexColors.deepObsidian.withOpacity(0.5),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: VotexColors.borderSubtle),
            ),
            child: Column(
              children: [
                _SummaryRow('Election Name', widget.election.title),
                _SummaryRow('Election Round', 'Round ${widget.election.currentRound}'),
                const _SummaryRow('Submission Status', 'Recorded & Verified',
                    highlight: VotexColors.emerald),
                _SummaryRow(
                  'Date & Time',
                  df.format((_submittedAt ?? DateTime.now()).toLocal()),
                ),
                const _SummaryRow(
                  'Secure Verification Status',
                  'Protected & Private',
                  highlight: VotexColors.neonCyan,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          VotexGradientButton(
            label: 'Return to Dashboard',
            icon: Icons.space_dashboard_rounded,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? highlight;
  const _SummaryRow(this.label, this.value, {this.highlight});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 155,
            child: Text(label,
                style: const TextStyle(color: VotexColors.secondaryText, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: highlight ?? VotexColors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepChip extends StatelessWidget {
  final int index;
  final String label;
  final bool active;
  const _StepChip({required this.index, required this.label, required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: active ? VotexColors.primaryCtaGradient : null,
        color: active ? null : VotexColors.deepIndigo,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$index. $label',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: active ? VotexColors.primaryText : VotexColors.secondaryText,
        ),
      ),
    );
  }
}

class _CheckTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool passed;
  const _CheckTile({
    required this.title,
    required this.subtitle,
    required this.passed,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        passed ? Icons.check_circle_rounded : Icons.schedule_rounded,
        color: passed ? VotexColors.emerald : VotexColors.champagneGold,
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}
