import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:votex_mobile/core/models/votex_models.dart';
import 'package:votex_mobile/core/network/votex_api_client.dart';
import 'package:votex_mobile/core/state/app_providers.dart';
import 'package:votex_mobile/core/storage/secure_storage.dart';
import 'package:votex_mobile/core/theme/votex_theme.dart';
import 'package:votex_mobile/features/admin/admin_shell.dart';
import 'package:votex_mobile/features/auth/onboarding_screen.dart';
import 'package:votex_mobile/features/auth/welcome_and_auth_screens.dart';
import 'package:votex_mobile/features/elections/election_detail_screen.dart';
import 'package:votex_mobile/features/kyc/kyc_verification_center_screen.dart';
import 'package:votex_mobile/features/trustee/trustee_shell.dart';
import 'package:votex_mobile/features/voter/voter_shell.dart';
import 'package:votex_mobile/features/voting/voting_booth_screen.dart';

Map<String, dynamic> _electionJson({bool withResults = true, String status = 'active'}) => {
      'id': '30000000-0000-0000-0000-000000000001',
      'title': 'National Civic Assembly General Election 2026',
      'subtitle': 'Constituency NA-01 — Cryptographically Sealed Ballot',
      'description': 'Official privacy-preserving election.',
      'constituency': 'NA-01 Federal Capital',
      'rules': '1. One verified citizen, one single-use voting pass per round.',
      'status': status,
      'currentRound': 1,
      'maxRunoffRounds': 2,
      'minEligibleVoters': 3,
      'minSubmittedBallots': 3,
      'startTime': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
      'endTime': DateTime.now().add(const Duration(hours: 36)).toIso8601String(),
      'chainId': 11155111,
      'contractAddress': '0x4B767a2856F695Cb1e797879236cfa306B5eC4F0',
      'stats': {
        'eligibleVoters': 1250,
        'submittedBallots': 894,
        'turnoutPercent': 71.5,
        'trusteeApprovals': 2,
      },
      'viewerState': {
        'isEligible': true,
        'hasVotedInCurrentRound': false,
        'receiptCode': null,
      },
      'myTrusteeSlot': 1,
      'myApprovalSubmitted': false,
      'canApproveNow': status == 'closed_awaiting_tally',
      'insufficientTurnoutVoidable': false,
      'candidates': [
        {
          'id': '20000000-0000-0000-0000-000000000001',
          'ballotSlot': 0,
          'fullName': 'Dr. Zafar Iqbal',
          'age': 48,
          'partyName': 'Civic Renewal Alliance',
          'partySlogan': 'Transparency First, Progress Always',
          'address': 'Sector F-7/2, Islamabad',
          'manifesto': 'Open civic budgets and digital infrastructure.',
          'qualifications': 'PhD Public Policy',
          'approvalStatus': 'approved',
        },
        {
          'id': '20000000-0000-0000-0000-000000000002',
          'ballotSlot': 1,
          'fullName': 'Barrister Fatima Noor',
          'age': 41,
          'partyName': 'Justice & Unity Front',
          'partySlogan': 'Law, Dignity, Opportunity',
          'address': 'Gulberg III, Lahore',
          'manifesto': 'Judicial modernization and renewable energy grids.',
          'qualifications': 'LL.M Constitutional Law',
          'approvalStatus': 'approved',
        },
      ],
      'results': withResults
          ? [
              {
                'id': 'res-1',
                'roundNumber': 1,
                'totalEligibleVoters': 1250,
                'totalSubmittedBallots': 894,
                'winnerCandidateId': '20000000-0000-0000-0000-000000000001',
                'winnerName': 'Dr. Zafar Iqbal',
                'isTie': false,
                'declaredVoid': false,
                'trusteeQuorumCount': 2,
                'candidateTallies': [
                  {
                    'candidateId': '20000000-0000-0000-0000-000000000001',
                    'fullName': 'Dr. Zafar Iqbal',
                    'partyName': 'Civic Renewal Alliance',
                    'votes': 520,
                    'percentage': 58.2,
                  },
                  {
                    'candidateId': '20000000-0000-0000-0000-000000000002',
                    'fullName': 'Barrister Fatima Noor',
                    'partyName': 'Justice & Unity Front',
                    'votes': 374,
                    'percentage': 41.8,
                  },
                ],
              }
            ]
          : [],
    };

VotexApiClient _fullMockApi() {
  http.Response ok(Object body, [int status = 200]) => http.Response(
        jsonEncode(body),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
  return VotexApiClient(
    client: MockClient((req) async {
      final path = req.url.path;
      if (path.endsWith('/elections/voter/dashboard')) {
        return ok({
          'welcomeName': 'Hamza Abdullah',
          'verificationStatus': 'approved',
          'evtTokenBalance': '1000000000000000000',
          'constituency': 'NA-01 Federal Capital',
          'activeElections': [_electionJson()],
          'upcomingElections': [_electionJson(status: 'scheduled')],
          'completedElections': [_electionJson(withResults: true, status: 'finalized')],
          'votingHistory': [
            {
              'electionId': '30000000-0000-0000-0000-000000000009',
              'electionTitle': 'Municipal Civic Council 2025',
              'roundNumber': 1,
              'receiptCode': 'VTX-8C4E219A-1',
              'participatedAt': DateTime.now().subtract(const Duration(days: 10)).toIso8601String(),
            }
          ],
        });
      }
      if (path.endsWith('/elections/candidate-applications/mine')) {
        return ok({'applications': []});
      }
      if (path.endsWith('/system/notifications')) {
        return ok({
          'notifications': [
            {
              'id': 'n1',
              'category': 'election_announcement',
              'title': 'General Election 2026 Open',
              'body': 'Your voting pass is verified for NA-01 Federal Capital.',
              'isRead': false,
              'createdAt': DateTime.now().toIso8601String(),
            }
          ],
        });
      }
      if (path.endsWith('/kyc/status')) {
        return ok({
          'kyc': {
            'registrationReference': 'VTX-KYC-2026-101',
            'state': 'MANUAL_REVIEW',
            'progressPercent': 72,
            'consentAccepted': false,
            'factors': {
              'mobile': {'status': 'verified', 'maskedValue': '+92 300 **** 1234'},
              'email': {'status': 'verified'},
              'cnic': {
                'status': 'manual_review',
                'formatValid': true,
                'providerStatus': 'Documents submitted; awaiting authorized review.',
              },
              'face': {'status': 'provider_unconfigured', 'failureReason': 'Awaiting provider credentials.'},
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
            'email': {'configured': true, 'activeProvider': 'GMAIL_SMTP_LIVE'},
            'faceAndLiveness': {'configured': false, 'activeProvider': 'AWAITING_CREDENTIALS_MANUAL_REVIEW'},
            'officialCnic': {'configured': false, 'activeProvider': 'REQUIRES_OFFICIAL_AUTHORIZATION'},
          },
        });
      }
      if (path.endsWith('/authorize-vote')) {
        return ok({'authorizationToken': 'a1b2c3d4e5f60718293a4b5c6d7e8f9012345678', 'expiresAt': '5m'});
      }
      if (path.endsWith('/cast-ballot')) {
        return ok({'recorded': true}, 201);
      }
      if (path.endsWith('/admin/dashboard')) {
        return ok({
          'metrics': {
            'totalRegisteredVoters': 1428,
            'approvedVoters': 1250,
            'pendingRegistrations': 142,
            'rejectedRegistrations': 36,
            'totalCandidates': 4,
            'activeElections': 1,
            'completedElections': 2,
            'totalSubmittedBallots': 894,
          },
          'elections': [_electionJson()],
        });
      }
      if (path.endsWith('/admin/voters')) {
        return ok({
          'voters': [
            {
              'profileId': 'vp-101',
              'userId': 'u-101',
              'fullName': 'Hamza Abdullah',
              'email': 'voter1@votex.civic',
              'cnicMasked': '*****-***01-1',
              'walletAddress': '0x70997970C51812dc3A010C7d01b50e0d17dc79C8',
              'verificationStatus': 'approved',
              'accountStatus': 'active',
            },
            {
              'profileId': 'vp-104',
              'userId': 'u-104',
              'fullName': 'Zainab Malik',
              'email': 'pending.voter@votex.civic',
              'cnicMasked': '*****-***04-4',
              'walletAddress': '0x15d34AAf54267DB7D7c367839AAf71A00a2C6A65',
              'verificationStatus': 'pending',
              'accountStatus': 'active',
            },
          ],
        });
      }
      if (path.endsWith('/admin/candidates')) {
        return ok({'candidates': _electionJson()['candidates']});
      }
      if (path.endsWith('/admin/trustees')) {
        return ok({
          'trustees': [
            {
              'id': 't1',
              'trusteeSlot': 1,
              'fullName': 'Justice Ayesha Siddiqui',
              'email': 'trustee1@votex.civic',
              'walletAddress': '0x1111111111111111111111111111111111111101',
              'completedApprovals': 4,
            },
          ],
        });
      }
      if (path.endsWith('/admin/audit-logs')) {
        return ok({
          'logs': [
            {
              'id': 1,
              'actorRole': 'admin',
              'action': 'VOTER_APPROVED',
              'entityType': 'voter_profile',
              'entryHash': 'f81c92a4b019e7724d518c0a21d9e0f4b6a7c8d9e0f1a2b3',
              'createdAt': DateTime.now().toIso8601String(),
            },
          ],
        });
      }
      if (path.endsWith('/admin/kyc/overview')) {
        return ok({
          'metrics': {
            'totalApplications': 4,
            'manualReviewQueue': 1,
            'fullyVerifiedApproved': 3,
            'flaggedApplications': 1,
            'incompleteVerification': 0,
          },
        });
      }
      if (path.endsWith('/admin/kyc/applications')) {
        return ok({
          'applications': [
            {
              'kycId': 'k1',
              'userId': 'u-104',
              'registrationReference': 'VTX-KYC-2026-104',
              'fullName': 'Zainab Malik',
              'email': 'pending.voter@votex.civic',
              'mobileMasked': '+92 300 **** 0104',
              'cnicMasked': '*****-***04-4',
              'state': 'MANUAL_REVIEW',
              'isFlagged': true,
              'mobileStatus': 'verified',
              'emailStatus': 'verified',
              'cnicStatus': 'document_submitted',
              'faceStatus': 'provider_unconfigured',
              'biometricStatus': 'not_enrolled',
            },
          ],
        });
      }
      if (path.endsWith('/admin/kyc/audit-trail')) {
        return ok({'reviews': []});
      }
      if (path.endsWith('/trustee/dashboard')) {
        final closed = _electionJson(status: 'closed_awaiting_tally');
        return ok({
          'trustee': {'id': 't1', 'trusteeSlot': 1, 'walletAddress': '0x1111111111111111111111111111111111111101'},
          'pendingActions': [closed],
          'assignedElections': [closed, _electionJson(withResults: true, status: 'finalized')],
          'completedActions': [
            {
              'id': 'h1',
              'electionTitle': 'Municipal Civic Council 2025',
              'roundNumber': 1,
              'approvedAt': DateTime.now().toIso8601String(),
            }
          ],
        });
      }
      if (path.contains('/elections/30000000-0000-0000-0000-000000000001')) {
        return ok({'election': _electionJson(withResults: true, status: 'finalized')});
      }
      return ok({});
    }),
  );
}

class _StaticAuth extends AuthNotifier {
  _StaticAuth(VotexApiClient api, VotexUserModel user) : super(api, VotexSecureStorage()) {
    state = AuthState(initialized: true, user: user, token: 'mock-jwt', sandboxOtpPreview: '123456');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('civic.votex/biometrics'), (call) async {
      return {
        'available': false,
        'methods': <String>[],
        'primaryMethod': 'none',
        'platform': 'android',
        'message': 'Fallback active.',
      };
    });
  });

  final voterUser = VotexUserModel.fromJson({
    'id': 'u-101',
    'email': 'voter1@votex.civic',
    'fullName': 'Hamza Abdullah',
    'phone': '+923005550100',
    'role': 'voter',
    'status': 'active',
    'emailVerified': true,
    'walletAddress': '0x70997970C51812dc3A010C7d01b50e0d17dc79C8',
    'voterProfile': {
      'id': 'vp-101',
      'cnicMasked': '*****-***01-1',
      'age': 26,
      'constituency': 'NA-01 Federal Capital',
      'address': 'Sector F-8, Islamabad',
      'walletAddress': '0x70997970C51812dc3A010C7d01b50e0d17dc79C8',
      'verificationStatus': 'approved',
      'nadraAdapter': 'SANDBOX_MOCK',
      'evtTokenBalance': '1000000000000000000',
      'onchainVerified': true,
    },
  });

  final adminUser = VotexUserModel.fromJson({
    'id': 'u-admin',
    'email': 'admin@votex.civic',
    'fullName': 'Chief Election Commissioner',
    'phone': '+92519201100',
    'role': 'admin',
    'status': 'active',
    'emailVerified': true,
  });

  final trusteeUser = VotexUserModel.fromJson({
    'id': 'u-trustee',
    'email': 'trustee1@votex.civic',
    'fullName': 'Justice Ayesha Siddiqui',
    'phone': '+92519201101',
    'role': 'trustee',
    'status': 'active',
    'emailVerified': true,
    'trusteeProfile': {
      'id': 't1',
      'trusteeSlot': 1,
      'walletAddress': '0x1111111111111111111111111111111111111101',
      'publicKeyHex': '0x04pub',
      'isActive': true,
    },
  });

  Future<void> pumpAndCheckNoOverflow(
    WidgetTester tester,
    Size viewport,
    Widget screen,
    VotexUserModel user, {
    List<String> tapLabels = const [],
    bool scrollDown = true,
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final errors = <FlutterErrorDetails>[];
    final prevHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      errors.add(details);
    };

    try {
      final api = _fullMockApi();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            apiClientProvider.overrideWithValue(api),
            authProvider.overrideWith((_) => _StaticAuth(api, user)),
          ],
          child: MaterialApp(
            theme: VotexTheme.dark(),
            home: screen,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 800));

      if (scrollDown) {
        final scrollables = find.byType(Scrollable);
        if (scrollables.evaluate().isNotEmpty) {
          await tester.drag(scrollables.first, const Offset(0, -450));
          await tester.pump(const Duration(milliseconds: 400));
          await tester.drag(scrollables.first, const Offset(0, -450));
          await tester.pump(const Duration(milliseconds: 400));
        }
      }

      for (final label in tapLabels) {
        final finder = find.text(label);
        if (finder.evaluate().isNotEmpty) {
          await tester.tap(finder.first);
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump(const Duration(milliseconds: 600));
        }
      }
    } finally {
      FlutterError.onError = prevHandler;
    }

    if (errors.isNotEmpty) {
      final summary = errors.map((e) => e.toString().split('\n').take(12).join('\n')).join('\n===\n');
      fail('LAYOUT OVERFLOW / ERROR DETECTED at ${viewport.width}x${viewport.height}:\n$summary');
    }
  }

  const narrowPhone = Size(360, 780);
  const stdPhone = Size(412, 915);
  const desktop = Size(1280, 820);

  testWidgets('Audit 01: Auth Screens (Onboarding, Welcome, Login, Register, OTP, Forgot) @ 360x780',
      (tester) async {
    await pumpAndCheckNoOverflow(tester, narrowPhone, const OnboardingScreen(), voterUser);
    await pumpAndCheckNoOverflow(tester, narrowPhone, const WelcomeScreen(), voterUser);
    await pumpAndCheckNoOverflow(tester, narrowPhone, const LoginScreen(), voterUser);
    await pumpAndCheckNoOverflow(tester, narrowPhone, const VoterRegisterScreen(), voterUser);
    await pumpAndCheckNoOverflow(tester, narrowPhone, const OtpVerificationScreen(), voterUser);
    await pumpAndCheckNoOverflow(tester, narrowPhone, const ForgotPasswordScreen(), voterUser);
  });

  testWidgets('Audit 02: VoterShell ALL 5 Tabs @ 360x780 & 412x915', (tester) async {
    await pumpAndCheckNoOverflow(
      tester,
      narrowPhone,
      const VoterShell(),
      voterUser,
      tapLabels: ['Elections', 'Alerts', 'Guides', 'Profile'],
    );
    await pumpAndCheckNoOverflow(
      tester,
      stdPhone,
      const VoterShell(),
      voterUser,
      tapLabels: ['Elections', 'Alerts', 'Guides', 'Profile'],
    );
  });

  testWidgets('Audit 03: KycVerificationCenterScreen @ 360x780 & 412x915', (tester) async {
    await pumpAndCheckNoOverflow(tester, narrowPhone, const KycVerificationCenterScreen(), voterUser);
    await pumpAndCheckNoOverflow(tester, stdPhone, const KycVerificationCenterScreen(), voterUser);
  });

  testWidgets('Audit 04: ElectionDetailScreen & VotingBoothScreen @ 360x780', (tester) async {
    await pumpAndCheckNoOverflow(
      tester,
      narrowPhone,
      const ElectionDetailScreen(electionId: '30000000-0000-0000-0000-000000000001'),
      voterUser,
    );
    final el = ElectionModel.fromJson(_electionJson());
    await pumpAndCheckNoOverflow(
      tester,
      narrowPhone,
      VotingBoothScreen(election: el),
      voterUser,
      tapLabels: ['Enter Ballot Booth'],
    );
  });

  testWidgets('Audit 05: AdminShell ALL 6 Tabs @ 360x780 Mobile & 1280x820 Desktop', (tester) async {
    await pumpAndCheckNoOverflow(
      tester,
      narrowPhone,
      const AdminShell(),
      adminUser,
      tapLabels: ['Voters', 'Candidates', 'Elections', 'Audit & Trust', 'KYC Center'],
    );
    await pumpAndCheckNoOverflow(
      tester,
      desktop,
      const AdminShell(),
      adminUser,
      tapLabels: ['Voters', 'Candidates', 'Elections', 'Audit & Trust', 'KYC Center'],
    );
  });

  testWidgets('Audit 06: TrusteeShell ALL 4 Tabs @ 360x780 Mobile & 1280x820 Desktop', (tester) async {
    await pumpAndCheckNoOverflow(
      tester,
      narrowPhone,
      const TrusteeShell(),
      trusteeUser,
      tapLabels: ['Approvals', 'History', 'Governance'],
    );
    await pumpAndCheckNoOverflow(
      tester,
      desktop,
      const TrusteeShell(),
      trusteeUser,
      tapLabels: ['Approvals', 'History', 'Governance'],
    );
  });
}
