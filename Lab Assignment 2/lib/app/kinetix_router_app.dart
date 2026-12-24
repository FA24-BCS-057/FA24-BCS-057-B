import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/kinetix_design_system.dart';
import '../modules/identity/presentation/state/identity_controller.dart';
import '../modules/identity/presentation/views/create_account_view.dart';
import '../modules/identity/presentation/views/launch_splash_view.dart';
import '../modules/identity/presentation/views/recover_password_view.dart';
import '../modules/identity/presentation/views/sign_in_view.dart';
import '../modules/identity/presentation/views/verify_email_view.dart';
import '../modules/identity/presentation/views/welcome_intro_view.dart';
import '../modules/profile/presentation/views/account_profile_view.dart';
import '../modules/workspace/presentation/views/identity_home_view.dart';

/// Named route registry for KinetixAuth 057.
class KinetixRoutes {
  const KinetixRoutes._();

  static const String splash = '/splash';
  static const String welcome = '/welcome';
  static const String signIn = '/sign-in';
  static const String register = '/register';
  static const String verifyEmail = '/verify-email';
  static const String recoverPassword = '/recover-password';
  static const String home = '/home';
  static const String profile = '/profile';
}

/// Strict authentication gate guarding protected routes (`/home` & `/profile`).
///
/// Unauthenticated access is blocked immediately and redirected to [SignInView]
/// with an explicit security notice banner.
class ProtectedWorkspaceGate extends ConsumerWidget {
  const ProtectedWorkspaceGate({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(identityControllerProvider);
    if (!state.isAuthenticated) {
      return const SignInView(
        guardNotice:
            'Authentication is required to access your Digital Identity '
            'Passport. Please sign in first.',
      );
    }
    return child;
  }
}

/// Root MaterialApp configuring theme, route table, and strict auth guards.
class KinetixRouterApp extends StatelessWidget {
  const KinetixRouterApp({
    super.key,
    this.initialRoute = KinetixRoutes.splash,
    this.splashDuration = const Duration(milliseconds: 1150),
    this.verifyCooldownSeconds = 45,
  });

  final String initialRoute;
  final Duration splashDuration;
  final int verifyCooldownSeconds;

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    Widget page;
    switch (settings.name) {
      case KinetixRoutes.splash:
        page = LaunchSplashView(minimumDisplayDuration: splashDuration);
      case KinetixRoutes.welcome:
        page = const WelcomeIntroView();
      case KinetixRoutes.signIn:
        page = const SignInView();
      case KinetixRoutes.register:
        page = const CreateAccountView();
      case KinetixRoutes.verifyEmail:
        page = VerifyEmailView(initialCooldownSeconds: verifyCooldownSeconds);
      case KinetixRoutes.recoverPassword:
        page = const RecoverPasswordView();
      case KinetixRoutes.home:
        page = const ProtectedWorkspaceGate(child: IdentityHomeView());
      case KinetixRoutes.profile:
        page = const ProtectedWorkspaceGate(child: AccountProfileView());
      default:
        page = const SignInView();
    }

    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => page,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KinetixAuth 057',
      debugShowCheckedModeBanner: false,
      theme: KinetixTheme.buildLightTheme(),
      initialRoute: initialRoute,
      onGenerateRoute: _onGenerateRoute,
    );
  }
}
