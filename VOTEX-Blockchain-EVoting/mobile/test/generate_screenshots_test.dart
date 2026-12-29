import 'dart:convert';
import 'dart:io';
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
import 'package:votex_mobile/features/admin/admin_kyc_view.dart';
import 'package:votex_mobile/features/admin/admin_shell.dart';
import 'package:votex_mobile/features/auth/welcome_and_auth_screens.dart';
import 'package:votex_mobile/features/elections/election_detail_screen.dart';
import 'package:votex_mobile/features/kyc/kyc_verification_center_screen.dart';
import 'package:votex_mobile/features/trustee/trustee_shell.dart';
import 'package:votex_mobile/features/voter/voter_shell.dart';
import 'package:votex_mobile/features/voting/voting_booth_screen.dart';

Future<void> _loadRealFonts() async {
  Future<void> loadFont(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final p in paths) {
      final f = File(p);
      if (f.existsSync()) {
        final bytes = await f.readAsBytes();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
    }
    await loader.load();
  }

  const matIcon = r'C:\SC\flutter\bin\cache\artifacts\material_fonts\MaterialIcons-Regular.otf';
  const robotoReg = r'C:\SC\flutter\bin\cache\artifacts\material_fonts\Roboto-Regular.ttf';
  const segoe = r'C:\Windows\Fonts\segoeui.ttf';
  const segoeBold = r'C:\Windows\Fonts\segoeuib.ttf';
  const consola = r'C:\Windows\Fonts\consola.ttf';

  await loadFont('MaterialIcons', [matIcon]);
  await loadFont('Roboto', [robotoReg, segoe, segoeBold]);
  await loadFont('VotexSans', [segoe, segoeBold]);
  await loadFont('VotexDisplay', [segoeBold, segoe]);
  await loadFont('VotexMono', [consola]);
}

Map<String, dynamic> _sampleElectionJson({bool withResults = false, String status = 'active'}) {
  return {
    'id': '30000000-0000-0000-0000-000000000001',
    'title': 'National Civic Assembly General Election 2026',
    'subtitle': 'Constituency NA-01 — Cryptographically Sealed Ballot',
    'description':
        'Official privacy-preserving blockchain election powered by Ethereum Sepolia UUPS smart contracts, single-use EVT tokens, and 2-of-3 Trustee threshold decryption.',
    'constituency': 'NA-01 Federal Capital',
    'rules':
        '1. One verified citizen, one single-use EVT token per round.\n2. Maximum 8 approved candidates per round.\n3. Ballots are ECIES-encrypted; zero plaintext choices are logged.\n4. 2-of-3 Trustees certify tallies after minimum turnout (3+) is met.',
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
      'trusteeApprovals': withResults ? 2 : 1,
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
        'manifesto': 'Open civic budgets and verifiable digital public infrastructure.',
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
      {
        'id': '20000000-0000-0000-0000-000000000003',
        'ballotSlot': 2,
        'fullName': 'Engr. Bilal Qureshi',
        'age': 45,
        'partyName': 'Future Tech Democratic Party',
        'partySlogan': 'Smart Cities, Empowered Citizens',
        'address': 'Clifton Block 5, Karachi',
        'manifesto': 'Universal fiber broadband and solar community microgrids.',
        'qualifications': 'MSc Systems Engineering',
        'approvalStatus': 'approved',
      },
      {
        'id': '20000000-0000-0000-0000-000000000004',
        'ballotSlot': 3,
        'fullName': 'Prof. Hina Shahzad',
        'age': 52,
        'partyName': 'Green Horizon Coalition',
        'partySlogan': 'Clean Air, Fair Economy',
        'address': 'University Town, Peshawar',
        'manifesto': 'Climate-resilient agriculture and STEM schooling.',
        'qualifications': 'MPhil Environmental Economics',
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
              'tallyRootHash': '0x94d8f20e7b11a5c3d90f8c27a1e6c90e4b19f88c219a0b3e7f4a21c34810e2d1',
              'trusteeQuorumCount': 2,
              'candidateTallies': [
                {
                  'candidateId': '20000000-0000-0000-0000-000000000001',
                  'fullName': 'Dr. Zafar Iqbal',
                  'partyName': 'Civic Renewal Alliance',
                  'votes': 368,
                  'percentage': 41.2,
                },
                {
                  'candidateId': '20000000-0000-0000-0000-000000000002',
                  'fullName': 'Barrister Fatima Noor',
                  'partyName': 'Justice & Unity Front',
                  'votes': 274,
                  'percentage': 30.6,
                },
                {
                  'candidateId': '20000000-0000-0000-0000-000000000003',
                  'fullName': 'Engr. Bilal Qureshi',
                  'partyName': 'Future Tech Democratic Party',
                  'votes': 152,
                  'percentage': 17.0,
                },
                {
                  'candidateId': '20000000-0000-0000-0000-000000000004',
                  'fullName': 'Prof. Hina Shahzad',
                  'partyName': 'Green Horizon Coalition',
                  'votes': 100,
                  'percentage': 11.2,
                },
              ],
            }
          ]
        : [],
  };
}

VotexApiClient _mockApiClient() {
  http.Response jsonOk(Object body, [int status = 200]) => http.Response(
        jsonEncode(body),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  final mock = MockClient((req) async {
    final path = req.url.path;
    if (path.endsWith('/elections/voter/dashboard')) {
      return jsonOk({
          'welcomeName': 'Hamza Abdullah',
          'verificationStatus': 'approved',
          'evtTokenBalance': '1000000000000000000',
          'constituency': 'NA-01 Federal Capital',
          'activeElections': [_sampleElectionJson()],
          'upcomingElections': [],
          'completedElections': [_sampleElectionJson(withResults: true, status: 'finalized')],
          'votingHistory': [
            {
              'electionId': '30000000-0000-0000-0000-000000000009',
              'electionTitle': 'Municipal Civic Council 2025',
              'roundNumber': 1,
              'receiptCode': 'VTX-8C4E219A-1',
              'participatedAt': DateTime.now().subtract(const Duration(days: 12)).toIso8601String(),
            }
          ],
        });
    }
    if (path.endsWith('/system/notifications')) {
      return jsonOk({
          'notifications': [
            {
              'id': 'n1',
              'category': 'election_announcement',
              'title': 'General Election 2026 Open',
              'body': 'Your 1.0 EVT voting right is verified for NA-01.',
              'isRead': false,
              'createdAt': DateTime.now().toIso8601String(),
            }
          ],
        });
    }
    if (path.endsWith('/authorize-vote')) {
      return jsonOk({
          'authorizationToken': 'a1b2c3d4e5f60718293a4b5c6d7e8f9012345678',
          'expiresAt': '5m 00s',
        });
    }
    if (path.endsWith('/cast-ballot')) {
      return jsonOk({
          'recorded': true,
          'electionId': '30000000-0000-0000-0000-000000000001',
          'roundNumber': 1,
          'receiptCode': 'VTX-9F3A11BC-1',
          'receiptHash': '0x9f3a11bc77e8920a1c4d5e6f708192a3b4c5d6e7f8091a2b3c4d5e6f7a8b9c0d',
          'ballotCommitment': '0x44ab90e1c2f7d8a3501b92e4c7f1d28a6e5b4019a8c3d7f2e10984b2c5a6d7e8',
          'submittedAt': DateTime.now().toIso8601String(),
          'evtBurned': '1.0 EVT',
          'privacyGuarantee':
              'Your ballot has been cryptographically sealed under the 2-of-3 Trustee threshold key. Neither Administrators nor Trustees can inspect your selection.',
        }, 201);
    }
    if (path.endsWith('/admin/dashboard')) {
      return jsonOk({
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
          'elections': [_sampleElectionJson()],
        });
    }
    if (path.endsWith('/admin/voters')) {
      return jsonOk({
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
              'profileId': 'vp-102',
              'userId': 'u-102',
              'fullName': 'Amina Farooq',
              'email': 'voter2@votex.civic',
              'cnicMasked': '*****-***02-2',
              'walletAddress': '0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC',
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
      return jsonOk({'candidates': _sampleElectionJson()['candidates']});
    }
    if (path.endsWith('/admin/trustees')) {
      return jsonOk({
          'trustees': [
            {
              'id': 't1',
              'trusteeSlot': 1,
              'fullName': 'Justice Ayesha Siddiqui',
              'email': 'trustee1@votex.civic',
              'walletAddress': '0x1111111111111111111111111111111111111101',
              'completedApprovals': 4,
            },
            {
              'id': 't2',
              'trusteeSlot': 2,
              'fullName': 'Dr. Tariq Mehmood',
              'email': 'trustee2@votex.civic',
              'walletAddress': '0x2222222222222222222222222222222222222202',
              'completedApprovals': 4,
            },
            {
              'id': 't3',
              'trusteeSlot': 3,
              'fullName': 'Prof. Sanaullah Khan',
              'email': 'trustee3@votex.civic',
              'walletAddress': '0x3333333333333333333333333333333333333303',
              'completedApprovals': 3,
            },
          ],
        });
    }
    if (path.endsWith('/admin/audit-logs')) {
      return jsonOk({
          'logs': [
            {
              'id': 42,
              'actorRole': 'voter',
              'action': 'SEALED_BALLOT_COMMITTED',
              'entityType': 'election',
              'entryHash': 'f81c92a4b019e7724d518c0a21d9e0f4b6a7c8d9e0f1a2b3',
              'createdAt': DateTime.now().toIso8601String(),
            },
            {
              'id': 41,
              'actorRole': 'admin',
              'action': 'VOTER_APPROVED',
              'entityType': 'voter_profile',
              'entryHash': '3c90e1a8f24d107b6e8412a5c3d9e1f0a2b4c6d8e0f2a4b6',
              'createdAt': DateTime.now().subtract(const Duration(minutes: 15)).toIso8601String(),
            },
          ],
        });
    }
    if (path.endsWith('/trustee/dashboard')) {
      final closedEl = _sampleElectionJson(status: 'closed_awaiting_tally');
      return jsonOk({
          'trustee': {
            'id': 'trustee-acc-1',
            'trusteeSlot': 1,
            'walletAddress': '0x1111111111111111111111111111111111111101',
          },
          'pendingActions': [closedEl],
          'assignedElections': [closedEl, _sampleElectionJson(withResults: true, status: 'finalized')],
          'completedActions': [
            {
              'id': 'h1',
              'electionTitle': 'Municipal Civic Council 2025',
              'roundNumber': 1,
              'decryptionShareProof': '7e41c89a0b34f51290a8c7d6e5f4a3b2c1d0',
              'approvedAt': DateTime.now().subtract(const Duration(days: 10)).toIso8601String(),
            }
          ],
        });
    }
    if (path.endsWith('/kyc/status')) {
      return jsonOk({
        'kyc': {
          'registrationReference': 'VTX-KYC-2026-101',
          'state': 'MANUAL_REVIEW',
          'progressPercent': 72,
          'consentAccepted': true,
          'factors': {
            'mobile': {'status': 'verified', 'maskedValue': '+92 300 **** 0100'},
            'email': {'status': 'verified'},
            'cnic': {
              'status': 'manual_review',
              'formatValid': true,
              'providerStatus': 'CNIC encrypted documents submitted; awaiting authorized KYC review.',
            },
            'face': {
              'status': 'passed',
              'confidence': 94.6,
            },
            'liveness': {'status': 'passed', 'score': 96.2},
            'biometric': {'status': 'enabled', 'method': 'fingerprint'},
            'adminApproval': {'status': 'under_review'},
          },
          'attempts': [
            {
              'id': 'a1',
              'factor': 'email',
              'outcome': 'passed',
              'providerName': 'GMAIL_SMTP_LIVE',
              'createdAt': DateTime.now().toIso8601String(),
            },
          ],
        },
        'providers': {
          'sms': {'configured': false, 'activeProvider': 'AWAITING_CREDENTIALS'},
          'email': {'configured': true, 'activeProvider': 'RESEND_LIVE + GMAIL_SMTP_LIVE'},
          'faceAndLiveness': {'configured': false, 'activeProvider': 'AWAITING_CREDENTIALS_MANUAL_REVIEW'},
          'officialCnic': {'configured': false, 'activeProvider': 'REQUIRES_OFFICIAL_AUTHORIZATION'},
        },
      });
    }
    if (path.endsWith('/admin/kyc/overview')) {
      return jsonOk({
        'metrics': {
          'totalApplications': 1428,
          'manualReviewQueue': 142,
          'fullyVerifiedApproved': 1250,
          'flaggedApplications': 12,
          'incompleteVerification': 24,
        },
      });
    }
    if (path.endsWith('/admin/kyc/applications')) {
      return jsonOk({
        'applications': [
          {
            'kycId': 'k-104',
            'userId': 'u-104',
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
            'faceStatus': 'passed',
            'biometricStatus': 'enabled',
          },
          {
            'kycId': 'k-105',
            'userId': 'u-105',
            'registrationReference': 'VTX-KYC-2026-105',
            'fullName': 'Saad Qureshi',
            'email': 'saad.qureshi@votex.civic',
            'mobileMasked': '+92 321 **** 8842',
            'cnicMasked': '*****-***42-7',
            'state': 'MANUAL_REVIEW',
            'isFlagged': true,
            'mobileStatus': 'verified',
            'emailStatus': 'verified',
            'cnicStatus': 'manual_review',
            'faceStatus': 'manual_review',
            'biometricStatus': 'not_enrolled',
          },
          {
            'kycId': 'k-101',
            'userId': 'u-101',
            'registrationReference': 'VTX-KYC-2026-101',
            'fullName': 'Hamza Abdullah',
            'email': 'voter1@votex.civic',
            'mobileMasked': '+92 300 **** 0101',
            'cnicMasked': '*****-***01-1',
            'state': 'APPROVED',
            'isFlagged': false,
            'mobileStatus': 'verified',
            'emailStatus': 'verified',
            'cnicStatus': 'official_verified',
            'faceStatus': 'passed',
            'biometricStatus': 'enabled',
          },
        ],
      });
    }
    if (path.endsWith('/admin/kyc/audit-trail')) {
      return jsonOk({
        'reviews': [
          {
            'id': 'rev-1',
            'action': 'approve',
            'adminName': 'Chief Election Commissioner',
            'reason': 'All identity factors and encrypted CNIC documents verified.',
          },
          {
            'id': 'rev-2',
            'action': 'unmask_cnic',
            'adminName': 'Chief Election Commissioner',
            'reason': 'Cross-checking front CNIC digits against voter registration roll.',
          },
        ],
      });
    }
    if (path.contains('/elections/30000000-0000-0000-0000-000000000001')) {
      return jsonOk({'election': _sampleElectionJson(withResults: true, status: 'finalized')});
    }
    return jsonOk({});
  });
  return VotexApiClient(client: mock);
}

class _StaticAuthNotifier extends AuthNotifier {
  _StaticAuthNotifier(VotexApiClient api, VotexUserModel user)
      : super(api, FakeSecureStorage()) {
    state = AuthState(initialized: true, user: user, token: 'mock-jwt');
  }
}

class FakeSecureStorage extends VotexSecureStorage {}

Future<void> _settleReveals(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 1100));
}

void main() {
  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('civic.votex/biometrics'), (call) async {
      return {
        'available': true,
        'methods': ['fingerprint'],
        'primaryMethod': 'fingerprint',
        'platform': 'android',
        'message': 'Android Hardware BiometricPrompt ready.',
      };
    });
    await _loadRealFonts();
  });

  final voterUser = VotexUserModel.fromJson({
    'id': '10000000-0000-0000-0000-000000000101',
    'email': 'voter1@votex.civic',
    'fullName': 'Hamza Abdullah',
    'phone': '+92-300-5550100',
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
    'id': '10000000-0000-0000-0000-000000000001',
    'email': 'admin@votex.civic',
    'fullName': 'Chief Election Commissioner',
    'phone': '+92-51-9201100',
    'role': 'admin',
    'status': 'active',
    'emailVerified': true,
    'walletAddress': '0x8A92eE482620685d24Ea0DB581677e9379Cd2390',
  });

  final trusteeUser = VotexUserModel.fromJson({
    'id': '10000000-0000-0000-0000-000000000011',
    'email': 'trustee1@votex.civic',
    'fullName': 'Justice Ayesha Siddiqui',
    'phone': '+92-51-9201101',
    'role': 'trustee',
    'status': 'active',
    'emailVerified': true,
    'walletAddress': '0x1111111111111111111111111111111111111101',
    'trusteeProfile': {
      'id': 'trustee-acc-1',
      'trusteeSlot': 1,
      'walletAddress': '0x1111111111111111111111111111111111111101',
      'publicKeyHex': '0x04votex_trustee_pubkey_slot_1',
      'isActive': true,
    },
  });

  const outDir = '../../docs/screenshots';

  testWidgets('SS 01: Mobile Welcome Screen', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VotexTheme.light(),
          home: const WelcomeScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('$outDir/01_mobile_welcome.png'));
  });

  testWidgets('SS 02: Mobile Citizen Voter Registration with Realistic Data Entry', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VotexTheme.light(),
          home: const VoterRegisterScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    // Populate real citizen data entry fields (clean citizen form — zero raw hex wallet input!)
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Hamza Abdullah');
    await tester.enterText(fields.at(1), '35202-1000001-1');
    await tester.enterText(fields.at(2), '26');
    await tester.enterText(fields.at(3), 'hamza.abdullah@votex.civic');
    await tester.enterText(fields.at(4), 'Voter@Votex2026!');
    await tester.pump(const Duration(milliseconds: 600));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/02_mobile_voter_registration_data_entry.png'),
    );
  });

  testWidgets('SS 03: Mobile Voter Dashboard (Verified + 1.0 EVT + Active Poll)', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _mockApiClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((_) => _StaticAuthNotifier(api, voterUser)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VotexTheme.light(),
          home: const VoterShell(),
        ),
      ),
    );
    await _settleReveals(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/03_mobile_voter_dashboard.png'),
    );
  });

  testWidgets('SS 04 & 05: Mobile Voting Booth (Candidate Selection + Sealed Private Receipt)', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _mockApiClient();
    final election = ElectionModel.fromJson(_sampleElectionJson());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((_) => _StaticAuthNotifier(api, voterUser)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VotexTheme.light(),
          home: VotingBoothScreen(election: election),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    // Step 1 -> Enter Ballot Booth
    await tester.tap(find.text('Enter Ballot Booth'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 800));

    // Step 2 -> Select a Candidate
    await tester.tap(find.text('Dr. Zafar Iqbal'));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/04_mobile_voting_booth_selection.png'),
    );

    // Step 3 -> Open Confirm Dialog & Submit Official Vote
    await tester.tap(find.text('Confirm Selection & Submit Vote'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Submit Official Vote'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 800));

    // Step 4 -> Clean Candidate-Free & Hash-Free Confirmation Screen
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/05_mobile_sealed_ballot_receipt.png'),
    );
  });

  testWidgets('SS 06 & 07: Windows Desktop Admin Portal (Command, Voter DataTable & Create Election Data Entry)', (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _mockApiClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((_) => _StaticAuthNotifier(api, adminUser)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VotexTheme.light(),
          home: const AdminShell(),
        ),
      ),
    );
    await _settleReveals(tester);

    // Capture Admin Enterprise Command Center (with Spline Area Chart + Verification Breakdown + Collapsible Sidebar)
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/10_desktop_admin_command_center.png'),
    );

    // Switch to Voters DataTable Tab
    await tester.tap(find.text('Voters'));
    await _settleReveals(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/06_desktop_admin_voter_datatable.png'),
    );

    await tester.tap(find.text('Elections').first);
    await _settleReveals(tester);
    await tester.tap(find.text('Create Election'));
    await tester.pump(const Duration(milliseconds: 500));

    final dlgFields = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    await tester.enterText(dlgFields.at(0), 'Provincial Senate By-Election 2026');
    await tester.enterText(dlgFields.at(1), 'NA-02 Islamabad Metropolitan');
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/07_desktop_admin_create_election_data_entry.png'),
    );
  });

  testWidgets('SS 08: Windows Desktop Independent Trustee Console (2-of-3 Quorum Signing)', (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _mockApiClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((_) => _StaticAuthNotifier(api, trusteeUser)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VotexTheme.light(),
          home: const TrusteeShell(),
        ),
      ),
    );
    await _settleReveals(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/08_desktop_trustee_quorum_console.png'),
    );
  });

  testWidgets('SS 09: Certified Election Results & Turnout Analytics (Desktop)', (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _mockApiClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((_) => _StaticAuthNotifier(api, voterUser)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VotexTheme.light(),
          home: const ElectionDetailScreen(
            electionId: '30000000-0000-0000-0000-000000000001',
          ),
        ),
      ),
    );
    await _settleReveals(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/09_desktop_certified_results_analytics.png'),
    );
  });

  testWidgets('SS 11: Mobile Email OTP Verification with 6-Digit Data Entry & Live Countdown', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _mockApiClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((_) => _StaticAuthNotifier(api, voterUser)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VotexTheme.dark(),
          home: const OtpVerificationScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byType(TextField), '482916');
    await tester.pump(const Duration(milliseconds: 500));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/11_mobile_email_otp_verification.png'),
    );
  });

  testWidgets('SS 12: Mobile Multi-Layer Citizen KYC Verification Center', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _mockApiClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((_) => _StaticAuthNotifier(api, voterUser)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VotexTheme.dark(),
          home: const KycVerificationCenterScreen(),
        ),
      ),
    );
    await _settleReveals(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/12_mobile_kyc_verification_center.png'),
    );
  });

  testWidgets('SS 13 & 14: Desktop Admin KYC Verification Center & Candidates Portrait Grid', (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final api = _mockApiClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((_) => _StaticAuthNotifier(api, adminUser)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VotexTheme.dark(),
          home: const Scaffold(body: AdminKycCenterView()),
        ),
      ),
    );
    await _settleReveals(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/13_desktop_admin_kyc_center.png'),
    );

    // Switch to full AdminShell -> Candidates Portrait Grid
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith((_) => _StaticAuthNotifier(api, adminUser)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: VotexTheme.dark(),
          home: const AdminShell(),
        ),
      ),
    );
    await _settleReveals(tester);
    await tester.tap(find.text('Candidates').first);
    await _settleReveals(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$outDir/14_desktop_admin_candidates_grid.png'),
    );
  });
}
