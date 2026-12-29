import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/motion/scroll_animations.dart';
import '../../core/navigation/votex_transitions.dart';
import '../../core/services/camera_capture_service.dart';
import '../../core/services/device_biometric_service.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/votex_theme.dart';
import '../../core/widgets/votex_charts.dart';
import '../../core/widgets/votex_widgets.dart';

/// Premium Dark Multi-Layer Voter Identity Verification Center.
/// Tracks all 7 independent verification factors with real backend enforcement.
/// Never exposes raw biometric templates, private doc contents, or internal hashes.
class KycVerificationCenterScreen extends ConsumerStatefulWidget {
  const KycVerificationCenterScreen({super.key});

  @override
  ConsumerState<KycVerificationCenterScreen> createState() =>
      _KycVerificationCenterScreenState();
}

class _KycVerificationCenterScreenState
    extends ConsumerState<KycVerificationCenterScreen> {
  final _scrollCtrl = ScrollController();
  final _biometricService = VotexBiometricService();
  final _cameraService = VotexCameraService();

  bool _loading = true;
  bool _busy = false;
  String? _error;
  Map<String, dynamic>? _kyc;
  Map<String, dynamic>? _providers;
  BiometricAvailability? _deviceBio;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ref.read(apiClientProvider).get('/kyc/status'),
        _biometricService.checkAvailability(),
      ]);
      final res = results[0] as Map<String, dynamic>;
      final bio = results[1] as BiometricAvailability;
      if (!mounted) return;
      setState(() {
        _kyc = res['kyc'] as Map<String, dynamic>?;
        _providers = res['providers'] as Map<String, dynamic>?;
        _deviceBio = bio;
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

  Future<void> _acceptConsent() async {
    setState(() => _busy = true);
    try {
      final res = await ref.read(apiClientProvider).post('/kyc/consent', {
        'accepted': true,
        'consentVersion': 'v1.0-2026',
      });
      if (!mounted) return;
      setState(() {
        _kyc = res['kyc'] as Map<String, dynamic>?;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Biometric & identity consent recorded.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _openMobileOtpFlow() async {
    final user = ref.read(authProvider).user;
    final phoneCtrl = TextEditingController(text: user?.phone ?? '+92300');
    final otpCtrl = TextEditingController();
    bool codeSent = false;
    String? sandboxPreview;
    String? modalError;
    bool sending = false;
    int cooldown = 0;
    Timer? timer;

    await showVotexAnimatedDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          void startCooldown(int sec) {
            timer?.cancel();
            cooldown = sec;
            timer = Timer.periodic(const Duration(seconds: 1), (t) {
              if (!ctx.mounted) {
                t.cancel();
                return;
              }
              if (cooldown <= 1) {
                t.cancel();
                setModal(() => cooldown = 0);
              } else {
                setModal(() => cooldown -= 1);
              }
            });
          }

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.smartphone_rounded, color: VotexColors.neonCyan),
                SizedBox(width: 10),
                Expanded(child: Text('Mobile Number Verification')),
              ],
            ),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Enter your mobile number (e.g., +923001234567) to receive a 6-digit SMS verification code.',
                    style: TextStyle(fontSize: 12.5, color: VotexColors.secondaryText),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Mobile Number (E.164)',
                      prefixIcon: Icon(Icons.phone_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: VotexGradientButton(
                          label: cooldown > 0
                              ? 'Resend in ${cooldown}s'
                              : (codeSent ? 'Resend SMS Code' : 'Send SMS Code'),
                          loading: sending,
                          onPressed: cooldown > 0
                              ? null
                              : () async {
                                  setModal(() {
                                    sending = true;
                                    modalError = null;
                                  });
                                  try {
                                    final res = await ref
                                        .read(apiClientProvider)
                                        .post('/kyc/mobile/send-otp', {
                                      'phone': phoneCtrl.text.trim(),
                                    });
                                    setModal(() {
                                      sending = false;
                                      codeSent = true;
                                      sandboxPreview = res['sandboxOtpPreview']?.toString();
                                    });
                                    startCooldown(
                                        (res['resendCooldownSeconds'] as num?)?.toInt() ?? 60);
                                  } catch (e) {
                                    setModal(() {
                                      sending = false;
                                      modalError = e.toString();
                                    });
                                  }
                                },
                        ),
                      ),
                    ],
                  ),
                  if (sandboxPreview != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: VotexColors.champagneGold.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: VotexColors.champagneGold.withOpacity(0.4)),
                      ),
                      child: Text(
                        'Sandbox Dev Code (SMS provider unconfigured): $sandboxPreview',
                        style: const TextStyle(
                            fontSize: 12,
                            color: VotexColors.champagneGold,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                  if (codeSent) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: otpCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: const InputDecoration(
                        labelText: '6-Digit SMS OTP',
                        prefixIcon: Icon(Icons.pin_rounded),
                      ),
                    ),
                  ],
                  if (modalError != null) ...[
                    const SizedBox(height: 8),
                    Text(modalError!,
                        style: const TextStyle(color: VotexColors.danger, fontSize: 12.5)),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  timer?.cancel();
                  Navigator.of(ctx).pop();
                },
                child: const Text('Close'),
              ),
              if (codeSent)
                VotexGradientButton(
                  label: 'Verify Code',
                  onPressed: () async {
                    setModal(() => modalError = null);
                    try {
                      final res = await ref
                          .read(apiClientProvider)
                          .post('/kyc/mobile/verify-otp', {'code': otpCtrl.text.trim()});
                      timer?.cancel();
                      if (mounted) {
                        setState(() => _kyc = res['kyc'] as Map<String, dynamic>?);
                      }
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Mobile number verified successfully.')),
                        );
                      }
                    } catch (e) {
                      setModal(() => modalError = e.toString());
                    }
                  },
                ),
            ],
          );
        },
      ),
    );
    timer?.cancel();
  }

  Future<void> _openEmailOtpFlow() async {
    final user = ref.read(authProvider).user;
    final emailCtrl = TextEditingController(text: user?.email ?? '');
    final otpCtrl = TextEditingController();
    bool codeSent = false;
    String? sandboxPreview;
    String? modalError;
    bool sending = false;

    await showVotexAnimatedDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.mark_email_read_rounded, color: VotexColors.electricViolet),
              SizedBox(width: 10),
              Expanded(child: Text('Email Address Verification')),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                VotexGradientButton(
                  label: codeSent ? 'Resend Verification Email' : 'Send Verification Code',
                  loading: sending,
                  onPressed: () async {
                    setModal(() {
                      sending = true;
                      modalError = null;
                    });
                    try {
                      final res = await ref
                          .read(apiClientProvider)
                          .post('/kyc/email/send-otp', {'email': emailCtrl.text.trim()});
                      setModal(() {
                        sending = false;
                        codeSent = true;
                        sandboxPreview = res['sandboxOtpPreview']?.toString();
                      });
                    } catch (e) {
                      setModal(() {
                        sending = false;
                        modalError = e.toString();
                      });
                    }
                  },
                ),
                if (sandboxPreview != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: VotexColors.champagneGold.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Sandbox Dev Code (Email provider unconfigured): $sandboxPreview',
                      style: const TextStyle(
                          fontSize: 12,
                          color: VotexColors.champagneGold,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
                if (codeSent) ...[
                  const SizedBox(height: 14),
                  TextField(
                    controller: otpCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: '6-Digit Email OTP',
                      prefixIcon: Icon(Icons.pin_rounded),
                    ),
                  ),
                ],
                if (modalError != null) ...[
                  const SizedBox(height: 8),
                  Text(modalError!,
                      style: const TextStyle(color: VotexColors.danger, fontSize: 12.5)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            if (codeSent)
              VotexGradientButton(
                label: 'Verify Email',
                onPressed: () async {
                  try {
                    final res = await ref
                        .read(apiClientProvider)
                        .post('/kyc/email/verify', {'code': otpCtrl.text.trim()});
                    if (mounted) {
                      setState(() => _kyc = res['kyc'] as Map<String, dynamic>?);
                    }
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Email verified successfully.')),
                      );
                    }
                  } catch (e) {
                    setModal(() => modalError = e.toString());
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCnicSubmissionFlow() async {
    final cnicCtrl = TextEditingController();
    CapturedMediaResult? frontImg;
    CapturedMediaResult? backImg;
    String? modalError;
    bool submitting = false;

    await showVotexAnimatedDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.badge_rounded, color: VotexColors.champagneGold),
              SizedBox(width: 10),
              Expanded(child: Text('CNIC & Document Submission')),
            ],
          ),
          content: SizedBox(
            width: 450,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Documents are encrypted at rest and restricted to authorized verification officers. Format check alone never claims official NADRA verification.',
                    style: TextStyle(fontSize: 12, color: VotexColors.secondaryText),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: cnicCtrl,
                    decoration: const InputDecoration(
                      labelText: 'CNIC Number (XXXXX-XXXXXXX-X)',
                      prefixIcon: Icon(Icons.credit_card_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DocCaptureTile(
                    title: 'CNIC Front Side (Required)',
                    capturedBytes: frontImg?.bytes,
                    onCamera: () async {
                      try {
                        final res = await _cameraService.captureDocumentPhoto();
                        setModal(() {
                          frontImg = res;
                          modalError = null;
                        });
                      } catch (e) {
                        setModal(() => modalError = e.toString());
                      }
                    },
                    onGallery: () async {
                      try {
                        final res = await _cameraService.pickDocumentImage();
                        setModal(() {
                          frontImg = res;
                          modalError = null;
                        });
                      } catch (e) {
                        setModal(() => modalError = e.toString());
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  _DocCaptureTile(
                    title: 'CNIC Back Side (Recommended)',
                    capturedBytes: backImg?.bytes,
                    onCamera: () async {
                      try {
                        final res = await _cameraService.captureDocumentPhoto();
                        setModal(() {
                          backImg = res;
                          modalError = null;
                        });
                      } catch (e) {
                        setModal(() => modalError = e.toString());
                      }
                    },
                    onGallery: () async {
                      try {
                        final res = await _cameraService.pickDocumentImage();
                        setModal(() {
                          backImg = res;
                          modalError = null;
                        });
                      } catch (e) {
                        setModal(() => modalError = e.toString());
                      }
                    },
                  ),
                  if (modalError != null) ...[
                    const SizedBox(height: 10),
                    Text(modalError!,
                        style: const TextStyle(color: VotexColors.danger, fontSize: 12.5)),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            VotexGradientButton(
              label: 'Submit Encrypted CNIC',
              loading: submitting,
              onPressed: () async {
                if (frontImg == null) {
                  setModal(() => modalError = 'Please capture or select the CNIC front image.');
                  return;
                }
                setModal(() {
                  submitting = true;
                  modalError = null;
                });
                try {
                  final res = await ref.read(apiClientProvider).post('/kyc/cnic/submit', {
                    'cnic': cnicCtrl.text.trim(),
                    'cnicFrontBase64': frontImg!.base64Data,
                    if (backImg != null) 'cnicBackBase64': backImg!.base64Data,
                  });
                  if (mounted) {
                    setState(() => _kyc = res['kyc'] as Map<String, dynamic>?);
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          res['message']?.toString() ?? 'CNIC documents submitted securely.',
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  setModal(() {
                    submitting = false;
                    modalError = e.toString();
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openLiveFaceVerificationFlow() async {
    CapturedMediaResult? selfie;
    String? modalError;
    bool verifying = false;

    await showVotexAnimatedDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.face_retouching_natural_rounded, color: VotexColors.neonCyan),
              SizedBox(width: 10),
              Expanded(child: Text('Live Facial & Liveness Check')),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: VotexColors.deepIndigo,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: VotexColors.borderSubtle),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Anti-Spoofing Capture Checklist',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      SizedBox(height: 6),
                      Text('• Use live front camera only (photos/screens are rejected).',
                          style: TextStyle(fontSize: 12, color: VotexColors.secondaryText)),
                      Text('• Ensure bright, even lighting with face centered.',
                          style: TextStyle(fontSize: 12, color: VotexColors.secondaryText)),
                      Text('• Remove sunglasses or face coverings before capturing.',
                          style: TextStyle(fontSize: 12, color: VotexColors.secondaryText)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (selfie != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(selfie!.bytes, height: 180, fit: BoxFit.cover),
                  )
                else
                  Container(
                    height: 130,
                    decoration: BoxDecoration(
                      color: VotexColors.midnightBlue,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: VotexColors.neonCyan.withOpacity(0.35)),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_front_rounded,
                            size: 38, color: VotexColors.neonCyan),
                        SizedBox(height: 8),
                        Text('Tap below to open live front camera',
                            style: TextStyle(color: VotexColors.secondaryText, fontSize: 12.5)),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      final captured = await _cameraService.captureLiveSelfie();
                      setModal(() {
                        selfie = captured;
                        modalError = null;
                      });
                    } catch (e) {
                      setModal(() => modalError = e.toString());
                    }
                  },
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: Text(selfie == null ? 'Capture Live Selfie' : 'Retake Live Selfie'),
                ),
                if (modalError != null) ...[
                  const SizedBox(height: 10),
                  Text(modalError!,
                      style: const TextStyle(color: VotexColors.danger, fontSize: 12.5)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            VotexGradientButton(
              label: 'Run Facial Verification',
              loading: verifying,
              onPressed: selfie == null
                  ? null
                  : () async {
                      setModal(() {
                        verifying = true;
                        modalError = null;
                      });
                      try {
                        final res = await ref.read(apiClientProvider).post('/kyc/face/verify', {
                          'selfieBase64': selfie!.base64Data,
                          'captureSource': 'live_camera',
                          'livenessChallengePassedClientSide': true,
                        });
                        if (mounted) {
                          setState(() => _kyc = res['kyc'] as Map<String, dynamic>?);
                        }
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (mounted) {
                          final status = res['faceStatus']?.toString() ?? 'manual_review';
                          final reason = res['failureReason']?.toString();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                reason ?? 'Facial verification result: ${status.toUpperCase()}',
                              ),
                            ),
                          );
                        }
                      } catch (e) {
                        setModal(() {
                          verifying = false;
                          modalError = e.toString();
                        });
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setupDeviceBiometrics() async {
    setState(() => _busy = true);
    try {
      final avail = await _biometricService.checkAvailability();
      if (!avail.available) {
        final res = await ref.read(apiClientProvider).post('/kyc/biometric/enroll', {
          'available': false,
          'enabled': false,
          'method': 'none',
          'platform': avail.platform,
          'localAuthVerified': false,
        });
        if (!mounted) return;
        setState(() {
          _deviceBio = avail;
          _kyc = res['kyc'] as Map<String, dynamic>?;
          _busy = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(avail.message)),
        );
        return;
      }

      final auth = await _biometricService.authenticate(
        title: 'Enable VOTEX Biometric Lock',
        subtitle: 'Confirm your device fingerprint or Face ID to protect ballot submission',
      );
      if (!auth.authenticated) {
        if (!mounted) return;
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(auth.message)),
        );
        return;
      }

      final res = await ref.read(apiClientProvider).post('/kyc/biometric/enroll', {
        'available': true,
        'enabled': true,
        'method': auth.method,
        'platform': avail.platform,
        'localAuthVerified': true,
      });
      if (!mounted) return;
      setState(() {
        _deviceBio = avail;
        _kyc = res['kyc'] as Map<String, dynamic>?;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Device biometric protection enabled for sensitive actions.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VotexColors.deepObsidian,
      appBar: AppBar(
        backgroundColor: VotexColors.deepObsidian.withOpacity(0.92),
        title: const Text('Identity Verification Center'),
        actions: [
          IconButton(
            tooltip: 'Refresh Status',
            icon: const Icon(Icons.refresh_rounded, color: VotexColors.neonCyan),
            onPressed: _loadStatus,
          ),
        ],
      ),
      body: VotexAmbientBackdrop(
        scrollController: _scrollCtrl,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: VotexColors.neonCyan))
            : _error != null
                ? VotexEmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Verification Center Offline',
                    subtitle: _error!,
                    actionLabel: 'Retry Connection',
                    onAction: _loadStatus,
                  )
                : _buildContent(context),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final kyc = _kyc ?? {};
    final factors = (kyc['factors'] as Map<String, dynamic>?) ?? {};
    final mobile = (factors['mobile'] as Map<String, dynamic>?) ?? {};
    final email = (factors['email'] as Map<String, dynamic>?) ?? {};
    final cnic = (factors['cnic'] as Map<String, dynamic>?) ?? {};
    final face = (factors['face'] as Map<String, dynamic>?) ?? {};
    final liveness = (factors['liveness'] as Map<String, dynamic>?) ?? {};
    final bio = (factors['biometric'] as Map<String, dynamic>?) ?? {};
    final adminApp = (factors['adminApproval'] as Map<String, dynamic>?) ?? {};
    final progress = (kyc['progressPercent'] as num?)?.toDouble() ?? 0;
    final stateLabel = (kyc['state']?.toString() ?? 'NOT_STARTED').replaceAll('_', ' ');
    final consentOk = kyc['consentAccepted'] == true;
    final attempts = (kyc['attempts'] as List<dynamic>?) ?? [];

    return Column(
      children: [
        VotexScrollProgressLine(controller: _scrollCtrl),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: CustomScrollView(
                controller: _scrollCtrl,
                slivers: [
                  // Hero Progress Banner
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: VotexColors.heroGradient,
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                              color: VotexColors.electricViolet.withOpacity(0.35)),
                        ),
                        child: Row(
                          children: [
                            VotexTurnoutRing(
                              percentage: progress,
                              label: 'Verified',
                              size: 112,
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  VotexStatusBadge(
                                    label: stateLabel,
                                    color: kyc['state'] == 'APPROVED'
                                        ? VotexColors.emerald
                                        : kyc['state'] == 'REJECTED' ||
                                                kyc['state'] == 'SUSPENDED'
                                            ? VotexColors.danger
                                            : VotexColors.neonCyan,
                                    icon: Icons.verified_user_rounded,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Multi-Layer Citizen Verification',
                                    style: Theme.of(context).textTheme.headlineSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Ref: ${kyc['registrationReference'] ?? 'Pending'} • Complete all required checks to unlock voting eligibility.',
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Admin Re-Verification / Additional Docs Alert Banner
                  if (adminApp['additionalDocsRequested'] == true ||
                      adminApp['status'] == 'reverification_required' ||
                      adminApp['status'] == 'rejected')
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      sliver: SliverToBoxAdapter(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: VotexColors.danger.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: VotexColors.danger.withOpacity(0.45)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded,
                                  color: VotexColors.danger),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  adminApp['additionalDocsMessage']?.toString() ??
                                      adminApp['reason']?.toString() ??
                                      'Action required from Election Commission.',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Biometric & Privacy Consent Banner
                  if (!consentOk)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                      sliver: SliverToBoxAdapter(
                        child: Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: VotexColors.cardSheenGradient,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: VotexColors.champagneGold.withOpacity(0.45)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.privacy_tip_rounded,
                                  color: VotexColors.champagneGold, size: 28),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Identity & Biometric Privacy Consent Required',
                                        style: TextStyle(fontWeight: FontWeight.w700)),
                                    SizedBox(height: 4),
                                    Text(
                                      'Your identity records remain strictly isolated from ballot selections. Raw fingerprint data is never collected.',
                                      style: TextStyle(
                                          fontSize: 12, color: VotexColors.secondaryText),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              VotexGradientButton(
                                label: 'Accept',
                                loading: _busy,
                                onPressed: _acceptConsent,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // 7 Individual Verification Factor Cards
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: VotexSectionHeader(
                        title: 'Verification Checklist',
                        subtitle: 'Each factor is independently verified by the backend',
                        accent: VotexColors.neonCyan,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _FactorCard(
                          icon: Icons.smartphone_rounded,
                          title: 'Mobile Number',
                          status: mobile['status']?.toString() ?? 'pending',
                          subtitle: mobile['maskedValue'] != null
                              ? 'Registered: ${mobile['maskedValue']}'
                              : 'Verify via SMS one-time code',
                          actionLabel:
                              mobile['status'] == 'verified' ? 'Verified' : 'Verify SMS',
                          onAction:
                              mobile['status'] == 'verified' ? null : _openMobileOtpFlow,
                        ),
                        _FactorCard(
                          icon: Icons.mark_email_read_rounded,
                          title: 'Email Address',
                          status: email['status']?.toString() ?? 'pending',
                          subtitle: email['status'] == 'verified'
                              ? 'Verified and bound to your citizen account'
                              : 'Mandatory before account approval',
                          actionLabel:
                              email['status'] == 'verified' ? 'Verified' : 'Verify Email',
                          onAction:
                              email['status'] == 'verified' ? null : _openEmailOtpFlow,
                        ),
                        _FactorCard(
                          icon: Icons.badge_rounded,
                          title: 'CNIC Identity & Documents',
                          status: cnic['status']?.toString() ?? 'pending',
                          subtitle: cnic['providerStatus']?.toString() ??
                              'Submit CNIC number and encrypted front/back photos',
                          actionLabel: cnic['status'] == 'official_verified'
                              ? 'Verified'
                              : 'Submit CNIC',
                          onAction: !consentOk
                              ? null
                              : (cnic['status'] == 'official_verified'
                                  ? null
                                  : _openCnicSubmissionFlow),
                        ),
                        _FactorCard(
                          icon: Icons.face_retouching_natural_rounded,
                          title: 'Live Facial Verification',
                          status: face['status']?.toString() ?? 'pending',
                          subtitle: face['failureReason']?.toString() ??
                              (face['confidence'] != null
                                  ? 'Match confidence: ${face['confidence']}%'
                                  : 'Capture a live selfie to match against your CNIC portrait'),
                          actionLabel:
                              face['status'] == 'passed' ? 'Passed' : 'Start Camera',
                          onAction: !consentOk
                              ? null
                              : (face['status'] == 'passed'
                                  ? null
                                  : _openLiveFaceVerificationFlow),
                        ),
                        _FactorCard(
                          icon: Icons.shield_outlined,
                          title: 'Anti-Spoofing Liveness Check',
                          status: liveness['status']?.toString() ?? 'pending',
                          subtitle: liveness['score'] != null
                              ? 'Liveness score: ${liveness['score']}%'
                              : 'Runs automatically during live facial verification',
                          actionLabel: liveness['status'] == 'passed' ? 'Passed' : null,
                          onAction: null,
                        ),
                        _FactorCard(
                          icon: Icons.fingerprint_rounded,
                          title: 'Fingerprint / Device Biometrics',
                          status: bio['status']?.toString() ?? 'not_enrolled',
                          subtitle:
                              '${_deviceBio?.message ?? 'Protects ballot confirmation locally.'} (Distinct from official NADRA fingerprint verification)',
                          actionLabel: bio['status'] == 'enabled'
                              ? 'Enabled'
                              : (_deviceBio?.available == true
                                  ? 'Enable Now'
                                  : 'Check Device'),
                          onAction:
                              bio['status'] == 'enabled' ? null : _setupDeviceBiometrics,
                        ),
                        _FactorCard(
                          icon: Icons.admin_panel_settings_rounded,
                          title: 'Election Commission Admin Approval',
                          status: adminApp['status']?.toString() ?? 'under_review',
                          subtitle: adminApp['reason']?.toString() ??
                              'Authorized KYC officers review your verified evidence without ever seeing your ballot choices.',
                          actionLabel: null,
                          onAction: null,
                        ),
                      ]),
                    ),
                  ),

                  // Provider Configuration Transparency Box
                  if (_providers != null)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                      sliver: SliverToBoxAdapter(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: VotexColors.darkNavy.withOpacity(0.75),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: VotexColors.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Verification Provider Transparency',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'SMS: ${(_providers!['sms'] as Map?)?['activeProvider']} • '
                                'Email: ${(_providers!['email'] as Map?)?['activeProvider']} • '
                                'Face: ${(_providers!['faceAndLiveness'] as Map?)?['activeProvider']} • '
                                'Official CNIC: ${(_providers!['officialCnic'] as Map?)?['activeProvider']}',
                                style: const TextStyle(
                                    fontSize: 11.5, color: VotexColors.secondaryText),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Recent Verification Attempts
                  if (attempts.isNotEmpty) ...[
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
                      sliver: SliverToBoxAdapter(
                        child: VotexSectionHeader(
                          title: 'Verification Activity History',
                          subtitle: 'Audited verification attempts & timestamps',
                          accent: VotexColors.electricViolet,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, idx) {
                            final a = attempts[idx] as Map<String, dynamic>;
                            final outcome = a['outcome']?.toString() ?? '';
                            final color = outcome == 'passed'
                                ? VotexColors.emerald
                                : outcome == 'failed'
                                    ? VotexColors.danger
                                    : VotexColors.champagneGold;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 11),
                              decoration: BoxDecoration(
                                color: VotexColors.darkNavy.withOpacity(0.7),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: VotexColors.borderSubtle),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.history_rounded, size: 18, color: color),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${a['factor']?.toString().toUpperCase()} — ${outcome.replaceAll('_', ' ').toUpperCase()}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700, fontSize: 12.5),
                                        ),
                                        if (a['failureReason'] != null)
                                          Text(
                                            a['failureReason'].toString(),
                                            style: const TextStyle(
                                                fontSize: 11.5,
                                                color: VotexColors.secondaryText),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          childCount: attempts.length.clamp(0, 8),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FactorCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String status;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _FactorCard({
    required this.icon,
    required this.title,
    required this.status,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  Color _statusColor() {
    switch (status) {
      case 'verified':
      case 'passed':
      case 'official_verified':
      case 'enabled':
      case 'approved':
        return VotexColors.emerald;
      case 'failed':
      case 'rejected':
      case 'suspended':
        return VotexColors.danger;
      case 'manual_review':
      case 'provider_unconfigured':
      case 'document_submitted':
      case 'format_validated':
      case 'under_review':
      case 'reverification_required':
        return VotexColors.champagneGold;
      default:
        return VotexColors.neonCyan;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _statusColor();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: VotexColors.cardSheenGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withOpacity(0.32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: c, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    VotexStatusBadge(
                      label: status.replaceAll('_', ' ').toUpperCase(),
                      color: c,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: VotexColors.secondaryText),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: onAction != null
                  ? VotexGradientButton(label: actionLabel!, onPressed: onAction)
                  : OutlinedButton(onPressed: null, child: Text(actionLabel!)),
            ),
          ],
        ],
      ),
    );
  }
}

class _DocCaptureTile extends StatelessWidget {
  final String title;
  final Uint8List? capturedBytes;
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  const _DocCaptureTile({
    required this.title,
    required this.capturedBytes,
    required this.onCamera,
    required this.onGallery,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: VotexColors.midnightBlue,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: capturedBytes != null
              ? VotexColors.emerald.withOpacity(0.5)
              : VotexColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                capturedBytes != null
                    ? Icons.check_circle_rounded
                    : Icons.upload_file_rounded,
                color: capturedBytes != null ? VotexColors.emerald : VotexColors.neonCyan,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ),
            ],
          ),
          if (capturedBytes != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(capturedBytes!, height: 90, width: double.infinity, fit: BoxFit.cover),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCamera,
                  icon: const Icon(Icons.camera_alt_rounded, size: 16),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onGallery,
                  icon: const Icon(Icons.photo_library_rounded, size: 16),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
