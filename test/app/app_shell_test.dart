import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:logfitness_membership_flutter/features/auth/login_screen.dart'
    show loginIdentifierFieldKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/app/app.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content_repository.dart';
import 'package:logfitness_membership_flutter/features/common/animated_count.dart';
import 'package:logfitness_membership_flutter/features/common/status_pill.dart';
import 'package:logfitness_membership_flutter/features/gym_info/gym_info_screen.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_screen.dart';
import 'package:logfitness_membership_flutter/supabase/app_claims.dart';
import 'package:logfitness_membership_flutter/supabase/principal.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Fixed extends PrincipalController {
  _Fixed(this.value);
  final Principal value;
  @override
  Principal build() => value;
}

/// The guest home's content: the bundled snapshot, read off disk up front.
/// The real provider reads the asset bundle and the network, which do not
/// complete inside a widget test's fake clock.
final MarketingContent _content = parseMarketingContent(
  jsonDecode(File(kMarketingBundledAsset).readAsStringSync()),
)!;

Future<void> _pump(WidgetTester tester, Principal p) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        principalProvider.overrideWith(() => _Fixed(p)),
        marketingContentProvider.overrideWith(
          (ref) => Stream<MarketingContent>.value(_content),
        ),
      ],
      child: const LogMemberApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a member lands in the shell with five tabs (no Classes)', (
    tester,
  ) async {
    await _pump(
      tester,
      const MemberPrincipal(
        AppClaims(orgId: 'o', branchIds: <String>[], memberId: 'm'),
      ),
    );
    const tabs = ['Home', 'Attendance', 'Check-in', 'Payments', 'Profile'];
    for (final label in tabs) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    // Exactly these five destinations, in this order; Classes is hidden.
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(
      bar.destinations.map((d) => (d as NavigationDestination).label),
      tabs,
    );
    expect(find.text('Classes'), findsNothing);

    await tester.tap(find.text('Payments').last);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
  });

  testWidgets('a member opens Gym info over the tabs and comes back', (
    tester,
  ) async {
    await _pump(
      tester,
      const MemberPrincipal(
        AppClaims(orgId: 'o', branchIds: <String>[], memberId: 'm'),
      ),
    );
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Gym info'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Gym info'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gym info'));
    await tester.pumpAndSettle();
    expect(find.byType(GymInfoScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('signed out lands on the guest home, not the login', (
    tester,
  ) async {
    await _pump(tester, const SignedOut());
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byKey(loginIdentifierFieldKey), findsNothing);
    expect(find.byKey(welcomeLogInKey), findsOneWidget);
    expect(find.text('Book a visit'), findsOneWidget);
  });

  testWidgets('guest home -> Sign in -> back returns to the guest home', (
    tester,
  ) async {
    await _pump(tester, const SignedOut());

    await tester.tap(find.byKey(welcomeLogInKey));
    await tester.pumpAndSettle();
    expect(find.byKey(loginIdentifierFieldKey), findsOneWidget);
    expect(find.byKey(welcomeLogInKey), findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byKey(loginIdentifierFieldKey), findsNothing);
    expect(find.byKey(welcomeLogInKey), findsOneWidget);
  });

  testWidgets('guest home -> Book a visit -> back returns to the guest home', (
    tester,
  ) async {
    await _pump(tester, const SignedOut());

    await tester.tap(find.text('Book a visit'));
    await tester.pumpAndSettle();
    // Nested under /welcome, so the app bar offers a way back.
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byKey(welcomeLogInKey), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byKey(welcomeLogInKey), findsOneWidget);
  });

  testWidgets('shared widgets render', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              StatusPill(label: 'Active', icon: Icons.check_circle),
              AnimatedCount(value: 23),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('23'), findsOneWidget);
  });
}
