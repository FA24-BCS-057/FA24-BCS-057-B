import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../modules/identity/presentation/state/identity_controller.dart';
import '../config/cloud_auth_env.dart';
import '../theme/kinetix_design_system.dart';
import 'kinetix_action_button.dart';
import 'kinetix_input_field.dart';
import 'kinetix_toast.dart';

/// Modal bottom sheet allowing runtime configuration of the Supabase Project URL
/// and Public Anon Key (persisted in local SharedPreferences — never committed).
class ConnectionConfigSheet extends ConsumerStatefulWidget {
  const ConnectionConfigSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ConnectionConfigSheet(),
    );
  }

  @override
  ConsumerState<ConnectionConfigSheet> createState() =>
      _ConnectionConfigSheetState();
}

class _ConnectionConfigSheetState extends ConsumerState<ConnectionConfigSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _urlController;
  late final TextEditingController _anonKeyController;

  @override
  void initState() {
    super.initState();
    final active =
        ref.read(identityControllerProvider.notifier).activeConfig;
    _urlController = TextEditingController(text: active.supabaseUrl);
    _anonKeyController = TextEditingController(text: active.supabaseAnonKey);
  }

  @override
  void dispose() {
    _urlController.dispose();
    _anonKeyController.dispose();
    super.dispose();
  }

  Future<void> _saveConfig() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final outcome = await ref
        .read(identityControllerProvider.notifier)
        .saveRuntimeCloudConfig(
          url: _urlController.text,
          anonKey: _anonKeyController.text,
        );
    if (!mounted) return;
    if (outcome.success) {
      Navigator.of(context).pop();
      KinetixToast.show(
        context,
        message: outcome.message ?? 'Supabase connection updated.',
        tone: KinetixTone.success,
      );
    } else {
      KinetixToast.show(
        context,
        message: outcome.message ?? 'Connection failed.',
        tone: KinetixTone.error,
      );
    }
  }

  Future<void> _clearOverride() async {
    final outcome = await ref
        .read(identityControllerProvider.notifier)
        .clearRuntimeCloudConfig();
    if (!mounted) return;
    Navigator.of(context).pop();
    KinetixToast.show(
      context,
      message: outcome.message ?? 'Local configuration cleared.',
      tone: outcome.success ? KinetixTone.info : KinetixTone.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(identityControllerProvider);
    final activeConfig =
        ref.read(identityControllerProvider.notifier).activeConfig;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: KinetixColors.pureWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 14, 24, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: KinetixColors.slateBorder,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: KinetixColors.midnightNavy,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.hub_outlined,
                      color: KinetixColors.glacierCyan,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Supabase Cloud Node',
                          style: KinetixTypography.display(18, weight: FontWeight.w700),
                        ),
                        Text(
                          'Source: ${state.cloudSourceLabel}',
                          style: KinetixTypography.mono(
                            11.5,
                            color: state.isCloudConfigured
                                ? KinetixColors.emeraldSuccess
                                : KinetixColors.amberWarning,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const KinetixInlineBanner(
                tone: KinetixTone.info,
                title: 'Zero-Secret Security Policy',
                message:
                    'Enter only your Supabase Project URL and public anon key '
                    '(never paste a service_role secret). Stored locally on this '
                    'device only, or pass via --dart-define at build time.',
              ),
              const SizedBox(height: 18),
              KinetixInputField(
                label: 'Supabase Project URL',
                hint: 'https://your-project-ref.supabase.co',
                controller: _urlController,
                prefixIcon: Icons.link_rounded,
                keyboardType: TextInputType.url,
                validator: (value) {
                  if (!CloudAuthEnv.isValidSupabaseUrl(value ?? '')) {
                    return 'Enter a valid HTTPS Supabase project URL.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              KinetixInputField(
                label: 'Public Anon Key',
                hint: 'eyJhbGciOiJIUzI1NiIsInR5cCI6...',
                controller: _anonKeyController,
                prefixIcon: Icons.vpn_key_outlined,
                obscureText: true,
                enableVisibilityToggle: true,
                validator: (value) {
                  final raw = (value ?? '').trim();
                  if (raw.toLowerCase().contains('service_role')) {
                    return 'Refused: never use a service_role key in a mobile app.';
                  }
                  if (!CloudAuthEnv.isValidPublicAnonKey(raw)) {
                    return 'Enter a valid public anon/publishable key.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Redirect URI: ${CloudAuthEnv.redirectUrl}',
                style: KinetixTypography.mono(
                  11,
                  color: KinetixColors.slateMuted,
                ),
              ),
              const SizedBox(height: 20),
              KinetixActionButton(
                label: 'Connect Cloud Node',
                icon: Icons.cloud_done_outlined,
                isLoading: state.isBusy,
                onPressed: _saveConfig,
              ),
              if (activeConfig.source == CloudAuthSource.localOverride) ...[
                const SizedBox(height: 10),
                KinetixActionButton(
                  label: 'Clear Local Override',
                  variant: KinetixButtonVariant.outlined,
                  onPressed: state.isBusy ? null : _clearOverride,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
