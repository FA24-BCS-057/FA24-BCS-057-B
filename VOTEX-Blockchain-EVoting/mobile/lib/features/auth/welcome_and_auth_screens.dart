import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/navigation/votex_transitions.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/votex_theme.dart';
import '../../core/widgets/votex_widgets.dart';
import 'splash_screen.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDesktop = AppConfig.isDesktopLayout(context);

    Widget heroPanel = Container(
      padding: const EdgeInsets.all(34),
      decoration: BoxDecoration(
        gradient: VotexColors.heroGradient,
        borderRadius: isDesktop
            ? const BorderRadius.only(
                topRight: Radius.circular(32),
                bottomRight: Radius.circular(32),
              )
            : BorderRadius.circular(26),
        border: Border.all(color: VotexColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Hero(tag: 'votex-brand-crest', child: VotexBrandMark(size: 62)),
          const SizedBox(height: 24),
          Text(
            'VOTEX',
            style: VotexTypography.display(
              fontSize: 38,
              letterSpacing: 2.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'The Future of Digital Democracy',
            style: VotexTypography.sans(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: VotexColors.goldAccent,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'A secure, private, and transparent national e-voting platform designed for citizens, election commissioners, and independent election trustees.',
            style: VotexTypography.body(
              fontSize: 14.5,
              height: 1.55,
              color: VotexColors.secondaryText,
            ),
          ),
          const SizedBox(height: 26),
          const Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _TrustPill(icon: Icons.verified_user_rounded, label: 'NADRA Verified'),
              _TrustPill(icon: Icons.lock_rounded, label: 'Private Ballot'),
              _TrustPill(icon: Icons.how_to_vote_rounded, label: 'Trustee Certified'),
            ],
          ),
        ],
      ),
    );

    Widget actionPanel = Padding(
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Welcome to VOTEX',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Sign in to your Citizen Voter, Election Commission Admin, or Independent Trustee portal.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 28),
              VotexGradientButton(
                label: 'Sign In to VOTEX',
                icon: Icons.login_rounded,
                onPressed: () => Navigator.of(context).push(
                  votexSlideFadeRoute(const LoginScreen()),
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  votexSlideFadeRoute(const VoterRegisterScreen()),
                ),
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text('Register as a Citizen Voter'),
              ),
              const SizedBox(height: 28),
              const Divider(),
              const SizedBox(height: 14),
              Row(
                children: [
                  const VotexLivePulseDot(color: VotexColors.tealAccent, size: 8),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Protected civic election platform • Available on Android, iOS & Windows',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: VotexColors.bgPrimary,
      body: SafeArea(
        child: isDesktop
            ? Row(
                children: [
                  Expanded(flex: 5, child: heroPanel),
                  Expanded(flex: 6, child: actionPanel),
                ],
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(children: [heroPanel, actionPanel]),
              ),
      ),
    );
  }
}

class _TrustPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _TrustPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: VotexColors.elevatedSurface.withOpacity(0.8),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: VotexColors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: VotexColors.neonCyan),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: VotexTypography.sans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: VotexColors.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await ref
        .read(authProvider.notifier)
        .login(_emailCtrl.text.trim(), _passCtrl.text);
    if (!mounted) return;
    if (ok) {
      final role = ref.read(authProvider).user!.role;
      Navigator.of(context).pushAndRemoveUntil(
        votexSlideFadeRoute(routeForRole(role)),
        (_) => false,
      );
    }
  }

  void _fillDemo(String email, String password) {
    _emailCtrl.text = email;
    _passCtrl.text = password;
  }

  Future<void> _openServerSettings() async {
    final ctrl = TextEditingController(text: AppConfig.apiBaseUrl);
    await showVotexAnimatedDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Server Connection'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your Render production URL (https://your-api.onrender.com/api/v1) or your PC local Wi-Fi URL.',
              style: TextStyle(fontSize: 12.5, color: VotexColors.secondaryText),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(
                labelText: 'Backend Server URL',
                hintText: 'https://votex-backend-api.onrender.com/api/v1',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              AppConfig.runtimeApiUrlOverride = null;
              await ref.read(secureStorageProvider).saveCustomApiUrl(null);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Reset Default'),
          ),
          VotexGradientButton(
            label: 'Save',
            onPressed: () async {
              final next = ctrl.text.trim();
              if (next.isNotEmpty) {
                AppConfig.runtimeApiUrlOverride = next;
                await ref.read(secureStorageProvider).saveCustomApiUrl(next);
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Server updated to ${AppConfig.apiBaseUrl}')),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign In'),
        actions: [
          IconButton(
            tooltip: 'Server Connection',
            icon: const Icon(Icons.dns_rounded),
            onPressed: _openServerSettings,
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(26),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const VotexBrandMark(size: 42),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('VOTEX Secure Sign In',
                                    style: Theme.of(context).textTheme.titleLarge),
                                Text('Citizen Voter • Admin • Trustee',
                                    style: Theme.of(context).textTheme.bodyMedium),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      if (auth.error != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: VotexColors.danger.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: VotexColors.danger.withOpacity(0.4),
                            ),
                          ),
                          child: Text(
                            auth.error!,
                            style: const TextStyle(color: VotexColors.danger, fontSize: 13),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Enter a valid email address'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passCtrl,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (v) =>
                            (v == null || v.isEmpty) ? 'Password is required' : null,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.of(context).push(
                            votexSlideFadeRoute(const ForgotPasswordScreen()),
                          ),
                          child: const Text('Forgot Password?'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      VotexGradientButton(
                        label: 'Sign In',
                        icon: Icons.arrow_forward_rounded,
                        loading: auth.loading,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 10),
                      Text(
                        'QUICK DEMO ACCOUNTS',
                        style: VotexTypography.sans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                          color: VotexColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ActionChip(
                            label: const Text('Voter 1'),
                            onPressed: () =>
                                _fillDemo('voter1@votex.civic', 'Voter@Votex2026!'),
                          ),
                          ActionChip(
                            label: const Text('Voter 2'),
                            onPressed: () =>
                                _fillDemo('voter2@votex.civic', 'Voter@Votex2026!'),
                          ),
                          ActionChip(
                            label: const Text('Admin'),
                            onPressed: () =>
                                _fillDemo('admin@votex.civic', 'Admin@Votex2026!'),
                          ),
                          ActionChip(
                            label: const Text('Trustee 1'),
                            onPressed: () =>
                                _fillDemo('trustee1@votex.civic', 'Trustee@Votex2026!'),
                          ),
                          ActionChip(
                            label: const Text('Trustee 2'),
                            onPressed: () =>
                                _fillDemo('trustee2@votex.civic', 'Trustee@Votex2026!'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VoterRegisterScreen extends ConsumerStatefulWidget {
  const VoterRegisterScreen({super.key});

  @override
  ConsumerState<VoterRegisterScreen> createState() => _VoterRegisterScreenState();
}

class _VoterRegisterScreenState extends ConsumerState<VoterRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController(text: '+92-300-5550199');
  final _cnicCtrl = TextEditingController();
  final _ageCtrl = TextEditingController(text: '24');
  final _constituencyCtrl = TextEditingController(text: 'NA-01 Federal Capital');
  final _addressCtrl = TextEditingController(text: 'Sector F-8, Islamabad');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _phoneCtrl.dispose();
    _cnicCtrl.dispose();
    _ageCtrl.dispose();
    _constituencyCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  /// Derives a clean internal digital voting wallet address seamlessly behind the scenes
  /// so ordinary citizens never have to type raw 42-character hex strings.
  String _deriveInternalCitizenWallet(String email, String cnic) {
    final digest = sha256.convert(utf8.encode('VOTEX-CITIZEN:$email:$cnic')).toString();
    return '0x${digest.substring(0, 40)}';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final wallet = _deriveInternalCitizenWallet(
      _emailCtrl.text.trim(),
      _cnicCtrl.text.trim(),
    );
    final ok = await ref.read(authProvider.notifier).registerVoter(
          fullName: _nameCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text,
          phone: _phoneCtrl.text.trim(),
          cnic: _cnicCtrl.text.trim(),
          age: int.tryParse(_ageCtrl.text.trim()) ?? 18,
          constituency: _constituencyCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          walletAddress: wallet,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushReplacement(
        votexSlideFadeRoute(const OtpVerificationScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Citizen Voter Registration')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Register to Vote',
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 6),
                      Text(
                        'Complete your citizen details below. Your national ID is kept strictly confidential and verified for one-person-one-vote eligibility.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 18),
                      if (auth.error != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: VotexColors.danger.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(auth.error!,
                              style: const TextStyle(color: VotexColors.danger)),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Full Legal Name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) => (v == null || v.trim().length < 2)
                            ? 'Full name required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _cnicCtrl,
                              decoration: const InputDecoration(
                                labelText: 'CNIC Number',
                                hintText: '35202-1234567-1',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                              validator: (v) => (v == null ||
                                      v.replaceAll(RegExp(r'\D'), '').length != 13)
                                  ? '13-digit CNIC required'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _ageCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Age (18+)'),
                              validator: (v) {
                                final n = int.tryParse(v ?? '');
                                return (n == null || n < 18) ? '18+ only' : null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Valid email required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password (min 8 characters)',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (v) => (v == null || v.length < 8)
                            ? 'Minimum 8 characters'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Mobile Number',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _constituencyCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Constituency',
                          prefixIcon: Icon(Icons.location_city_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Residential Address',
                          prefixIcon: Icon(Icons.home_outlined),
                        ),
                      ),
                      const SizedBox(height: 22),
                      VotexGradientButton(
                        label: 'Submit Citizen Registration',
                        icon: Icons.verified_user_rounded,
                        loading: auth.loading,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  ConsumerState<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _otpCtrl = TextEditingController();
  Timer? _cooldownTimer;
  int _resendSeconds = 60;
  bool _resending = false;
  String? _statusMessage;
  String? _localError;
  String? _latestSandboxCode;

  @override
  void initState() {
    super.initState();
    _startCooldown(60);
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _resendSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds -= 1);
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    setState(() {
      _localError = null;
      _statusMessage = null;
    });
    final code = _otpCtrl.text.trim();
    if (code.length != 6) {
      setState(() => _localError = 'Please enter the 6-digit verification code sent to your email.');
      return;
    }
    final ok = await ref.read(authProvider.notifier).verifyOtp(code);
    if (!mounted) return;
    if (ok) {
      final role = ref.read(authProvider).user!.role;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email verified successfully! Welcome to VOTEX.')),
      );
      Navigator.of(context).pushAndRemoveUntil(
        votexSlideFadeRoute(routeForRole(role)),
        (_) => false,
      );
    }
  }

  Future<void> _resendCode() async {
    if (_resendSeconds > 0 || _resending) return;
    setState(() {
      _resending = true;
      _localError = null;
      _statusMessage = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post('/auth/resend-otp');
      if (!mounted) return;
      final cd = (res['resendCooldownSeconds'] as num?)?.toInt() ?? 60;
      setState(() {
        _resending = false;
        _latestSandboxCode = res['sandboxOtpPreview']?.toString();
        _statusMessage = 'A fresh 6-digit verification code has been sent to your email.';
      });
      _startCooldown(cd);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _resending = false;
        _localError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final sandboxCode = _latestSandboxCode ?? auth.sandboxOtpPreview;
    final errorMsg = _localError ?? auth.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Email Verification')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(26),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.mark_email_read_outlined,
                        size: 52, color: VotexColors.neonCyan),
                    const SizedBox(height: 14),
                    Text('Enter 6-Digit Verification Code',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text(
                      'We sent a 6-digit code to ${auth.user?.email ?? 'your email'}. The code expires automatically in 10 minutes.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (sandboxCode != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: VotexColors.goldAccent.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: VotexColors.goldAccent.withOpacity(0.35),
                          ),
                        ),
                        child: Text(
                          'Sandbox Dev Code: $sandboxCode',
                          textAlign: TextAlign.center,
                          style: VotexTypography.sans(
                            fontWeight: FontWeight.w700,
                            color: VotexColors.goldAccent,
                          ),
                        ),
                      ),
                    ],
                    if (_statusMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: VotexColors.emerald.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _statusMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: VotexColors.emerald, fontSize: 12.5),
                        ),
                      ),
                    ],
                    if (errorMsg != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: VotexColors.danger.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          errorMsg,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: VotexColors.danger, fontSize: 12.5),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    TextField(
                      controller: _otpCtrl,
                      maxLength: 6,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: VotexTypography.display(fontSize: 24, letterSpacing: 8),
                      decoration: const InputDecoration(hintText: '000000'),
                    ),
                    const SizedBox(height: 14),
                    VotexGradientButton(
                      label: 'Verify & Continue',
                      loading: auth.loading,
                      onPressed: _verify,
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: (_resendSeconds > 0 || _resending) ? null : _resendCode,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(
                        _resendSeconds > 0
                            ? 'Resend Code in ${_resendSeconds}s'
                            : (_resending ? 'Sending...' : 'Resend Verification Code'),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        final role = ref.read(authProvider).user?.role ?? 'voter';
                        Navigator.of(context).pushAndRemoveUntil(
                          votexSlideFadeRoute(routeForRole(role)),
                          (_) => false,
                        );
                      },
                      child: const Text('Verify Later'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  bool _otpSent = false;
  bool _loading = false;
  String? _statusMsg;

  Future<void> _requestOtp() async {
    setState(() {
      _loading = true;
      _statusMsg = null;
    });
    try {
      final res = await ref
          .read(apiClientProvider)
          .post('/auth/forgot-password', {'email': _emailCtrl.text.trim()});
      final preview = res['sandboxOtpPreview'];
      setState(() {
        _otpSent = true;
        _statusMsg = preview != null
            ? 'Reset code sent. Code: $preview'
            : res['message']?.toString();
      });
    } catch (e) {
      setState(() => _statusMsg = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    setState(() {
      _loading = true;
      _statusMsg = null;
    });
    try {
      final res = await ref.read(apiClientProvider).post('/auth/reset-password', {
        'email': _emailCtrl.text.trim(),
        'otpCode': _otpCtrl.text.trim(),
        'newPassword': _newPassCtrl.text,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message']?.toString() ?? 'Password updated!')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      setState(() => _statusMsg = e.toString());
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Recover Your Account',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _emailCtrl,
                      decoration: const InputDecoration(labelText: 'Account Email'),
                    ),
                    if (_otpSent) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _otpCtrl,
                        decoration: const InputDecoration(labelText: '6-Digit Reset Code'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _newPassCtrl,
                        obscureText: true,
                        decoration:
                            const InputDecoration(labelText: 'New Password (8+ chars)'),
                      ),
                    ],
                    if (_statusMsg != null) ...[
                      const SizedBox(height: 12),
                      Text(_statusMsg!,
                          style: const TextStyle(color: VotexColors.neonCyan, fontSize: 13)),
                    ],
                    const SizedBox(height: 18),
                    VotexGradientButton(
                      label: _otpSent ? 'Update Password' : 'Send Reset Code',
                      loading: _loading,
                      onPressed: _otpSent ? _resetPassword : _requestOtp,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
