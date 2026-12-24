import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/kinetix_router_app.dart';
import 'modules/identity/data/gateways/supabase_identity_gateway.dart';
import 'modules/identity/presentation/state/identity_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  final gateway = await SupabaseIdentityGateway.initialize();

  runApp(
    ProviderScope(
      overrides: [
        identityGatewayProvider.overrideWithValue(gateway),
      ],
      child: const KinetixRouterApp(),
    ),
  );
}
