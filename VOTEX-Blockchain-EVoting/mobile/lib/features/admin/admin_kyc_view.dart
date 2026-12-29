import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/motion/scroll_animations.dart';
import '../../core/navigation/votex_transitions.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/votex_theme.dart';
import '../../core/widgets/votex_widgets.dart';

/// Enterprise Dark Admin KYC & Identity Verification Center.
/// Strict Ballot Privacy: Allows authorized KYC inspection & audited decisions
/// with ZERO access to individual ballot selections.
class AdminKycCenterView extends ConsumerStatefulWidget {
  final VoidCallback? onDecisionApplied;
  const AdminKycCenterView({super.key, this.onDecisionApplied});

  @override
  ConsumerState<AdminKycCenterView> createState() => _AdminKycCenterViewState();
}

class _AdminKycCenterViewState extends ConsumerState<AdminKycCenterView> {
  final _scrollCtrl = ScrollController();
  bool _loading = true;
  String? _error;
  String _search = '';
  String _filter = 'all';

  Map<String, dynamic> _metrics = {};
  List<Map<String, dynamic>> _applications = [];
  List<Map<String, dynamic>> _auditTrail = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final res = await Future.wait([
        api.get('/admin/kyc/overview'),
        api.get('/admin/kyc/applications', query: {
          if (_search.isNotEmpty) 'search': _search,
          'filter': _filter,
        }),
        api.get('/admin/kyc/audit-trail', query: {'limit': '25'}),
      ]);
      if (!mounted) return;
      setState(() {
        _metrics = (res[0]['metrics'] as Map<String, dynamic>?) ?? {};
        _applications = (res[1]['applications'] as List<dynamic>? ?? [])
            .map((e) => e as Map<String, dynamic>)
            .toList();
        _auditTrail = (res[2]['reviews'] as List<dynamic>? ?? [])
            .map((e) => e as Map<String, dynamic>)
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openApplicantDossier(String userId) async {
    try {
      final dossier =
          await ref.read(apiClientProvider).get('/admin/kyc/applications/$userId');
      if (!mounted) return;

      String? unmaskedCnic;
      await showVotexAnimatedDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setModal) {
            final app = (dossier['applicant'] as Map<String, dynamic>?) ?? {};
            final ver = (dossier['verification'] as Map<String, dynamic>?) ?? {};
            final docs = (dossier['documents'] as List<dynamic>?) ?? [];
            final attempts = (dossier['attempts'] as List<dynamic>?) ?? [];
            final reviews = (dossier['reviewHistory'] as List<dynamic>?) ?? [];

            Future<void> performDecision(String action, {bool requireReason = true}) async {
              final reasonCtrl = TextEditingController();
              final noteCtrl = TextEditingController();
              final ok = await showDialog<bool>(
                context: ctx,
                builder: (dCtx) => AlertDialog(
                  title: Text('Confirm: ${action.replaceAll('_', ' ').toUpperCase()}'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: reasonCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: requireReason ? 'Mandatory Reason' : 'Approval Note (Optional)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: noteCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Internal Reviewer Notes (Optional)',
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.of(dCtx).pop(false),
                        child: const Text('Cancel')),
                    VotexGradientButton(
                      label: 'Submit Decision',
                      onPressed: () => Navigator.of(dCtx).pop(true),
                    ),
                  ],
                ),
              );
              if (ok != true) return;
              try {
                await ref
                    .read(apiClientProvider)
                    .post('/admin/kyc/applications/$userId/decision', {
                  'action': action,
                  if (reasonCtrl.text.trim().isNotEmpty) 'reason': reasonCtrl.text.trim(),
                  if (noteCtrl.text.trim().isNotEmpty) 'internalNotes': noteCtrl.text.trim(),
                });
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('KYC decision "$action" recorded & audited.')),
                  );
                }
                _load();
                widget.onDecisionApplied?.call();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            }

            Future<void> requestUnmaskCnic() async {
              final ctrl = TextEditingController();
              final ok = await showDialog<bool>(
                context: ctx,
                builder: (dCtx) => AlertDialog(
                  title: const Text('Controlled CNIC Unmasking'),
                  content: TextField(
                    controller: ctrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Mandatory Justification (Immutably Audited)',
                    ),
                  ),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.of(dCtx).pop(false),
                        child: const Text('Cancel')),
                    VotexGradientButton(
                      label: 'Reveal CNIC',
                      onPressed: () => Navigator.of(dCtx).pop(true),
                    ),
                  ],
                ),
              );
              if (ok != true) return;
              try {
                final res = await ref
                    .read(apiClientProvider)
                    .post('/admin/kyc/applications/$userId/unmask-cnic', {
                  'reason': ctrl.text.trim(),
                });
                setModal(() => unmaskedCnic = res['fullCnic']?.toString());
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            }

            return AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.verified_user_rounded, color: VotexColors.neonCyan),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(app['fullName']?.toString() ?? 'Applicant'),
                        Text(
                          'Ref: ${app['registrationReference']} • ${ver['state']}',
                          style: const TextStyle(
                              fontSize: 12, color: VotexColors.secondaryText),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 680,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Identity Summary Panel
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: VotexColors.deepIndigo.withOpacity(0.75),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: VotexColors.borderSubtle),
                        ),
                        child: Column(
                          children: [
                            _KvRow('Applicant Email', app['email']?.toString() ?? ''),
                            _KvRow('Mobile (Masked)', app['mobileMasked']?.toString() ?? ''),
                            _KvRow('Constituency', app['constituency']?.toString() ?? ''),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text('CNIC Number',
                                      style: TextStyle(
                                          color: VotexColors.secondaryText, fontSize: 12.5)),
                                ),
                                Text(
                                  unmaskedCnic ?? app['cnicMasked']?.toString() ?? '',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                                const SizedBox(width: 8),
                                if (unmaskedCnic == null)
                                  TextButton(
                                    onPressed: requestUnmaskCnic,
                                    child: const Text('Unmask (Audited)'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Verification Evidence Matrix
                      const Text('Verification Evidence (Provider-Backed)',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _EvidencePill('Mobile OTP', ver['mobileStatus']?.toString() ?? ''),
                          _EvidencePill('Email', ver['emailStatus']?.toString() ?? ''),
                          _EvidencePill('CNIC', ver['cnicStatus']?.toString() ?? ''),
                          _EvidencePill(
                            'Face Match',
                            ver['faceConfidence'] != null
                                ? '${ver['faceStatus']} (${ver['faceConfidence']}%)'
                                : ver['faceStatus']?.toString() ?? '',
                          ),
                          _EvidencePill(
                            'Liveness',
                            ver['livenessScore'] != null
                                ? '${ver['livenessStatus']} (${ver['livenessScore']}%)'
                                : ver['livenessStatus']?.toString() ?? '',
                          ),
                          _EvidencePill(
                            'Device Biometrics',
                            '${ver['biometricStatus']} (${ver['biometricMethod']})',
                          ),
                        ],
                      ),
                      if (ver['faceFailureReason'] != null ||
                          ver['cnicProviderStatus'] != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Provider Notes: ${ver['faceFailureReason'] ?? ver['cnicProviderStatus']}',
                          style: const TextStyle(
                              fontSize: 12, color: VotexColors.champagneGold),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Submitted Private Documents
                      Text('Private Encrypted Identity Documents (${docs.length})',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 6),
                      if (docs.isEmpty)
                        const Text('No documents uploaded yet.',
                            style: TextStyle(
                                fontSize: 12, color: VotexColors.secondaryText))
                      else
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: docs.map((d) {
                            final dm = d as Map<String, dynamic>;
                            return Chip(
                              avatar: const Icon(Icons.lock_rounded,
                                  size: 16, color: VotexColors.neonCyan),
                              label: Text(
                                '${dm['documentType']} (${((dm['sizeBytes'] as num? ?? 0) / 1024).toStringAsFixed(1)} KB)',
                                style: const TextStyle(fontSize: 12),
                              ),
                            );
                          }).toList(),
                        ),
                      const SizedBox(height: 14),

                      // Decision Controls
                      const Text('Authorized KYC Actions (Immutably Logged)',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          VotexGradientButton(
                            label: 'Approve',
                            icon: Icons.check_rounded,
                            onPressed: () =>
                                performDecision('approve', requireReason: false),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => performDecision('reject'),
                            icon: const Icon(Icons.close_rounded,
                                color: VotexColors.danger, size: 17),
                            label: const Text('Reject',
                                style: TextStyle(color: VotexColors.danger)),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => performDecision('request_documents'),
                            icon: const Icon(Icons.upload_file_rounded, size: 17),
                            label: const Text('Request Docs'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => performDecision('request_reverification'),
                            icon: const Icon(Icons.refresh_rounded, size: 17),
                            label: const Text('Re-Verify'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => performDecision('flag'),
                            icon: const Icon(Icons.flag_rounded,
                                color: VotexColors.champagneGold, size: 17),
                            label: const Text('Flag'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => performDecision('suspend'),
                            icon: const Icon(Icons.block_rounded,
                                color: VotexColors.danger, size: 17),
                            label: const Text('Suspend'),
                          ),
                        ],
                      ),

                      if (attempts.isNotEmpty || reviews.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Audit Trail (${reviews.length} Admin Decisions • ${attempts.length} Verification Attempts)',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        ...reviews.take(5).map((r) {
                          final rm = r as Map<String, dynamic>;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• ${rm['action']?.toString().toUpperCase()} by ${rm['adminName']}: ${rm['reason']}',
                              style: const TextStyle(
                                  fontSize: 11.5, color: VotexColors.secondaryText),
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Close Dossier'),
                ),
              ],
            );
          },
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = AppConfig.isDesktopLayout(context);
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: VotexColors.neonCyan));
    }
    if (_error != null) {
      return VotexEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'KYC Center Unavailable',
        subtitle: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }

    return Column(
      children: [
        VotexScrollProgressLine(controller: _scrollCtrl),
        Expanded(
          child: CustomScrollView(
            controller: _scrollCtrl,
            slivers: [
              // Overview KPIs
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isDesktop ? 5 : 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: isDesktop ? 1.55 : 1.45,
                  ),
                  delegate: SliverChildListDelegate([
                    VotexMetricTile(
                      label: 'Total KYC',
                      value: '${_metrics['totalApplications'] ?? 0}',
                      numericValue: (_metrics['totalApplications'] as num?) ?? 0,
                      icon: Icons.assignment_ind_rounded,
                      accent: VotexColors.electricViolet,
                    ),
                    VotexMetricTile(
                      label: 'Manual Review',
                      value: '${_metrics['manualReviewQueue'] ?? 0}',
                      numericValue: (_metrics['manualReviewQueue'] as num?) ?? 0,
                      icon: Icons.pending_actions_rounded,
                      accent: VotexColors.champagneGold,
                    ),
                    VotexMetricTile(
                      label: 'Approved',
                      value: '${_metrics['fullyVerifiedApproved'] ?? 0}',
                      numericValue: (_metrics['fullyVerifiedApproved'] as num?) ?? 0,
                      icon: Icons.verified_rounded,
                      accent: VotexColors.emerald,
                    ),
                    VotexMetricTile(
                      label: 'Flagged',
                      value: '${_metrics['flaggedApplications'] ?? 0}',
                      numericValue: (_metrics['flaggedApplications'] as num?) ?? 0,
                      icon: Icons.flag_rounded,
                      accent: VotexColors.danger,
                    ),
                    VotexMetricTile(
                      label: 'Incomplete',
                      value: '${_metrics['incompleteVerification'] ?? 0}',
                      numericValue: (_metrics['incompleteVerification'] as num?) ?? 0,
                      icon: Icons.hourglass_bottom_rounded,
                      accent: VotexColors.neonCyan,
                    ),
                  ]),
                ),
              ),

              // Search + Status Filters
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 4, 22, 14),
                sliver: SliverToBoxAdapter(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: isDesktop ? 340 : double.infinity,
                        child: TextField(
                          decoration: const InputDecoration(
                            hintText: 'Search name, KYC ref, or masked CNIC...',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                          onSubmitted: (v) {
                            _search = v;
                            _load();
                          },
                        ),
                      ),
                      ...[
                        ('all', 'ALL'),
                        ('pending', 'PENDING'),
                        ('approved', 'APPROVED'),
                        ('rejected', 'REJECTED'),
                        ('flagged', 'FLAGGED'),
                        ('incomplete', 'INCOMPLETE'),
                      ].map(
                        (f) => ChoiceChip(
                          label: Text(f.$2),
                          selected: _filter == f.$1,
                          onSelected: (_) {
                            _filter = f.$1;
                            _load();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // KYC Applications Queue
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, idx) {
                      final a = _applications[idx];
                      final state = a['state']?.toString() ?? '';
                      final flagged = a['isFlagged'] == true;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: VotexColors.cardSheenGradient,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: flagged
                                ? VotexColors.danger.withOpacity(0.5)
                                : VotexColors.borderSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Text(a['fullName']?.toString() ?? 'Applicant',
                                          style: Theme.of(context).textTheme.titleMedium),
                                      VotexStatusBadge(
                                        label: state.replaceAll('_', ' '),
                                        color: state == 'APPROVED'
                                            ? VotexColors.emerald
                                            : state == 'REJECTED' || state == 'SUSPENDED'
                                                ? VotexColors.danger
                                                : VotexColors.champagneGold,
                                      ),
                                      if (flagged)
                                        const VotexStatusBadge(
                                          label: 'FLAGGED',
                                          color: VotexColors.danger,
                                          icon: Icons.flag_rounded,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Ref: ${a['registrationReference']} • CNIC: ${a['cnicMasked']} • Mobile: ${a['mobileMasked']}',
                                    style: const TextStyle(
                                        fontSize: 12, color: VotexColors.secondaryText),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      _EvidencePill('SMS', a['mobileStatus']?.toString() ?? ''),
                                      _EvidencePill('Email', a['emailStatus']?.toString() ?? ''),
                                      _EvidencePill('CNIC', a['cnicStatus']?.toString() ?? ''),
                                      _EvidencePill('Face', a['faceStatus']?.toString() ?? ''),
                                      _EvidencePill(
                                          'Bio', a['biometricStatus']?.toString() ?? ''),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            VotexGradientButton(
                              label: 'Inspect KYC',
                              icon: Icons.fact_check_rounded,
                              onPressed: () =>
                                  _openApplicantDossier(a['userId'].toString()),
                            ),
                          ],
                        ),
                      );
                    },
                    childCount: _applications.length,
                  ),
                ),
              ),

              if (_auditTrail.isNotEmpty) ...[
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(22, 4, 22, 10),
                  sliver: SliverToBoxAdapter(
                    child: VotexSectionHeader(
                      title: 'Immutable Admin KYC Audit Trail',
                      subtitle: 'Every approval, rejection, unmask & document access is logged',
                      accent: VotexColors.champagneGold,
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 32),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, idx) {
                        final r = _auditTrail[idx];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: VotexColors.darkNavy.withOpacity(0.72),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: VotexColors.borderSubtle),
                          ),
                          child: Text(
                            '${r['action']?.toString().toUpperCase()} • ${r['adminName']} — ${r['reason']}',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        );
                      },
                      childCount: _auditTrail.length.clamp(0, 8),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _KvRow extends StatelessWidget {
  final String k;
  final String v;
  const _KvRow(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
              child: Text(k,
                  style: const TextStyle(color: VotexColors.secondaryText, fontSize: 12.5))),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
        ],
      ),
    );
  }
}

class _EvidencePill extends StatelessWidget {
  final String label;
  final String status;
  const _EvidencePill(this.label, this.status);

  @override
  Widget build(BuildContext context) {
    final ok = status.startsWith('verified') ||
        status.startsWith('passed') ||
        status.startsWith('enabled') ||
        status.startsWith('official');
    final bad = status.startsWith('failed');
    final color = ok
        ? VotexColors.emerald
        : bad
            ? VotexColors.danger
            : VotexColors.champagneGold;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(
        '$label: ${status.replaceAll('_', ' ')}',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
