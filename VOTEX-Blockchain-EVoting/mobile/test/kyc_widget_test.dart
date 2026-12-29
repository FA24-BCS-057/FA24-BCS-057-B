import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:votex_mobile/core/network/votex_api_client.dart';
import 'package:votex_mobile/core/services/device_biometric_service.dart';
import 'package:votex_mobile/core/state/app_providers.dart';
import 'package:votex_mobile/core/theme/votex_theme.dart';
import 'package:votex_mobile/features/admin/admin_kyc_view.dart';
import 'package:votex_mobile/features/kyc/kyc_verification_center_screen.dart';

VotexApiClient _kycMockApi() {
  http.Response ok(Object body) => http.Response(
        jsonEncode(body),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
  return VotexApiClient(
    client: MockClient((req) async {
      final path = req.url.path;
      if (path.endsWith('/kyc/status')) {
        return ok({
          'kyc': {
            'registrationReference': 'VTX-KYC-2026-TST',
            'state': 'MANUAL_REVIEW',
            'progressPercent': 64,
            'consentAccepted': true,
            'factors': {
              'mobile': {'status': 'verified', 'maskedValue': '+92 300 **** 1234'},
              'email': {'status': 'verified'},
              'cnic': {
                'status': 'manual_review',
                'formatValid': true,
                'providerStatus': 'Awaiting official NADRA authorization; routed to manual review.',
              },
              'face': {
                'status': 'provider_unconfigured',
                'failureReason': 'Live facial provider awaiting credentials.',
              },
              'liveness': {'status': 'provider_unconfigured'},
              'biometric': {'status': 'not_available', 'method': 'none'},
              'adminApproval': {'status': 'under_review'},
            },
            'attempts': [
              {
                'id': 'a1',
                'factor': 'mobile',
                'outcome': 'passed',
                'providerName': 'SMS_SANDBOX',
                'createdAt': DateTime.now().toIso8601String(),
              }
            ],
          },
          'providers': {
            'sms': {'configured': false, 'activeProvider': 'AWAITING_CREDENTIALS'},
            'email': {'configured': false, 'activeProvider': 'AWAITING_CREDENTIALS'},
            'faceAndLiveness': {'configured': false, 'activeProvider': 'AWAITING_CREDENTIALS_MANUAL_REVIEW'},
            'officialCnic': {'configured': false, 'activeProvider': 'REQUIRES_OFFICIAL_AUTHORIZATION'},
          },
        });
      }
      if (path.endsWith('/admin/kyc/overview')) {
        return ok({
          'metrics': {
            'totalApplications': 4,
            'manualReviewQueue': 1,
            'fullyVerifiedApproved': 3,
            'flaggedApplications': 0,
            'incompleteVerification': 0,
          },
        });
      }
      if (path.endsWith('/admin/kyc/applications')) {
        return ok({
          'applications': [
            {
              'kycId': 'k1',
              'userId': 'u1',
              'registrationReference': 'VTX-KYC-2026-104',
              'fullName': 'Zainab Malik',
              'email': 'pending.voter@votex.civic',
              'mobileMasked': '+92 300 **** 0104',
              'cnicMasked': '*****-***04-4',
              'state': 'MANUAL_REVIEW',
              'isFlagged': false,
              'mobileStatus': 'verified',
              'emailStatus': 'verified',
              'cnicStatus': 'document_submitted',
              'faceStatus': 'provider_unconfigured',
              'biometricStatus': 'not_enrolled',
            }
          ],
        });
      }
      if (path.endsWith('/admin/kyc/audit-trail')) {
        return ok({'reviews': []});
      }
      return ok({});
    }),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('civic.votex/biometrics'), (call) async {
      if (call.method == 'checkAvailability') {
        return {
          'available': false,
          'methods': <String>[],
          'primaryMethod': 'none',
          'platform': 'android',
          'message': 'No biometric hardware in test environment.',
        };
      }
      return {'authenticated': false, 'errorCode': 'TEST', 'message': 'Test'};
    });
  });

  test('VotexBiometricService handles unsupported desktop/test runtime safely', () async {
    final svc = VotexBiometricService();
    final avail = await svc.checkAvailability();
    expect(avail.available, isFalse);
  });

  testWidgets('KycVerificationCenterScreen renders all 7 factors cleanly on Mobile', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(_kycMockApi())],
        child: MaterialApp(
          theme: VotexTheme.dark(),
          home: const KycVerificationCenterScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Identity Verification Center'), findsOneWidget);
    expect(find.text('Mobile Number'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('CNIC Identity & Documents'), 250);
    expect(find.text('CNIC Identity & Documents'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Live Facial Verification'), 250);
    expect(find.text('Live Facial Verification'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Fingerprint / Device Biometrics'), 250);
    expect(find.text('Fingerprint / Device Biometrics'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Election Commission Admin Approval'), 250);
    expect(find.text('Election Commission Admin Approval'), findsOneWidget);
  });

  testWidgets('AdminKycCenterView renders enterprise KYC metrics and masked applicant list on Desktop',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(_kycMockApi())],
        child: MaterialApp(
          theme: VotexTheme.dark(),
          home: const Scaffold(body: AdminKycCenterView()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Total KYC'), findsOneWidget);
    expect(find.text('Zainab Malik'), findsOneWidget);
    expect(find.text('Inspect KYC'), findsOneWidget);
  });
}
