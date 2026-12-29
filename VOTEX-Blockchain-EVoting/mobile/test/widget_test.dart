import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:votex_mobile/core/models/votex_models.dart';
import 'package:votex_mobile/core/motion/scroll_animations.dart';
import 'package:votex_mobile/core/theme/votex_theme.dart';
import 'package:votex_mobile/core/widgets/votex_charts.dart';
import 'package:votex_mobile/core/widgets/votex_widgets.dart';
import 'package:votex_mobile/features/auth/welcome_and_auth_screens.dart';

void main() {
  group('VOTEX Core Models & Privacy Unit Tests', () {
    test('VoterProfileModel formats 1e18 EVT token balance accurately', () {
      final vp = VoterProfileModel.fromJson({
        'id': 'vp-1',
        'cnicMasked': '*****-***01-1',
        'age': 26,
        'constituency': 'NA-01',
        'address': 'Islamabad',
        'walletAddress': '0x70997970C51812dc3A010C7d01b50e0d17dc79C8',
        'verificationStatus': 'approved',
        'nadraAdapter': 'SANDBOX_MOCK',
        'evtTokenBalance': '1000000000000000000',
        'onchainVerified': true,
      });
      expect(vp.evtFormatted, 1.0);
      expect(vp.cnicMasked, contains('*****'));
    });

    test('BallotReceiptModel preserves candidate-free privacy guarantee', () {
      final receipt = BallotReceiptModel.fromJson({
        'electionId': 'e-1',
        'roundNumber': 1,
        'receiptCode': 'VTX-9F3A11BC-1',
        'receiptHash': '0xabc',
        'ballotCommitment': '0xdef',
        'submittedAt': '2026-12-24T12:00:00Z',
        'evtBurned': '1.0 EVT',
        'privacyGuarantee': 'Your ballot has been cryptographically sealed.',
      });
      expect(receipt.receiptCode, 'VTX-9F3A11BC-1');
      expect(receipt.evtBurned, '1.0 EVT');
    });
  });

  group('VOTEX Cross-Platform Responsive Widget Tests (Mobile & Desktop)', () {
    testWidgets('WelcomeScreen renders VOTEX brand identity on Mobile viewport',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: VotexTheme.light(),
            home: const WelcomeScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('VOTEX'), findsOneWidget);
      expect(find.text('Sign In to VOTEX'), findsOneWidget);
      expect(find.text('Register as a Citizen Voter'), findsOneWidget);
    });

    testWidgets('VotexAdaptiveShell renders collapsible Sidebar on Desktop & Floating Dock on Mobile',
        (tester) async {
      Widget buildShell() => MaterialApp(
            theme: VotexTheme.dark(),
            home: VotexAdaptiveShell(
              roleLabel: 'ELECTION COMMISSION ADMIN',
              roleAccent: VotexColors.champagneGold,
              userName: 'Chief Commissioner',
              userSubtitle: 'admin@votex.civic',
              selectedIndex: 0,
              onSelectIndex: (_) {},
              onLogout: () {},
              items: const [
                VotexNavItem(
                  label: 'Command',
                  group: 'OVERVIEW',
                  icon: Icons.analytics_outlined,
                  activeIcon: Icons.analytics_rounded,
                ),
                VotexNavItem(
                  label: 'Voters',
                  group: 'OPERATIONS',
                  icon: Icons.people_outline,
                  activeIcon: Icons.people_rounded,
                ),
              ],
              body: const Center(child: Text('VOTEX Body')),
            ),
          );

      // 1. Desktop Viewport (1280x800) -> Collapsible Floating Sidebar + Ctrl+1 shortcut visible
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(buildShell());
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Ctrl+1'), findsOneWidget);
      expect(find.byTooltip('Collapse Sidebar'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // Collapse sidebar and verify toggle updates
      await tester.tap(find.byTooltip('Collapse Sidebar'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byTooltip('Expand Sidebar'), findsOneWidget);

      // 2. Mobile Viewport (390x844) -> Custom Floating Capsule Dock (no generic NavigationBar, no Ctrl+1)
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(buildShell());
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Ctrl+1'), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Command'), findsAtLeastNWidgets(2));

      addTearDown(tester.view.resetPhysicalSize);
    });

    testWidgets('VotexCandidateBarChart & VotexActivityAreaChart render analytics cleanly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: VotexTheme.dark(),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  VotexScrollReveal(
                    child: VotexActivityAreaChart(
                      points: [12, 28, 45, 72, 95],
                      labels: ['08:00', '10:00', '12:00', '14:00', '16:00'],
                    ),
                  ),
                  SizedBox(height: 16),
                  VotexCandidateBarChart(
                    winnerCandidateId: 'c1',
                    tallies: [
                      CandidateTallyModel(
                        candidateId: 'c1',
                        fullName: 'Dr. Zafar Iqbal',
                        partyName: 'Civic Renewal Alliance',
                        votes: 42,
                        percentage: 60.0,
                      ),
                      CandidateTallyModel(
                        candidateId: 'c2',
                        fullName: 'Barrister Fatima Noor',
                        partyName: 'Justice & Unity Front',
                        votes: 28,
                        percentage: 40.0,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Participation Momentum'), findsOneWidget);
      expect(find.text('Dr. Zafar Iqbal'), findsOneWidget);
      expect(find.text('42 votes • 60.0%'), findsOneWidget);
    });
  });
}
