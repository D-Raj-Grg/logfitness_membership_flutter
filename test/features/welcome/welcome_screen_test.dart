import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:logfitness_membership_flutter/app/locale_controller.dart';
import 'package:logfitness_membership_flutter/app/router.dart';
import 'package:logfitness_membership_flutter/app/theme.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content_repository.dart';
import 'package:logfitness_membership_flutter/features/common/skeleton_box.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/features/welcome/language_toggle.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/plans_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_screen.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The bundled snapshot, read straight off disk (the same file the app ships).
final MarketingContent _bundled = parseMarketingContent(
  jsonDecode(File(kMarketingBundledAsset).readAsStringSync()),
)!;

class _Harness {
  final List<Uri> launched = <Uri>[];
  bool launchResult = true;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  Stream<MarketingContent>? content,
  ThemeMode themeMode = ThemeMode.light,
  Locale? locale,
  Size size = const Size(400, 860),
  bool settle = true,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final _Harness harness = _Harness();
  final GoRouter router = GoRouter(
    initialLocation: AppRoutes.welcome,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
        routes: <RouteBase>[
          GoRoute(
            path: 'book',
            builder: (context, state) => const Text('book page'),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const Text('login page'),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        marketingContentProvider.overrideWith(
          (ref) => content ?? Stream<MarketingContent>.value(_bundled),
        ),
        localeStartupProvider.overrideWithValue(locale),
        externalLauncherProvider.overrideWithValue((Uri uri) async {
          harness.launched.add(uri);
          return harness.launchResult;
        }),
      ],
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          theme: appLightTheme,
          darkTheme: appDarkTheme,
          themeMode: themeMode,
          locale: ref.watch(localeProvider) ?? const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );
  // The loading skeleton pulses forever, so a loading test only pumps.
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump();
  }
  return harness;
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows Log in, Book a visit and the four tier names', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Book a visit'), findsOneWidget);
    for (final String name in <String>[
      'Gym',
      'Gym + Cardio',
      'Dance / Zumba',
      'Dance + Gym',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    // Hero tagline from the feed.
    expect(find.text('Train hard. Wear it louder.'), findsOneWidget);
  });

  testWidgets('selecting 3 months on Gym + Cardio shows Rs 7,920', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Rs 7,920'), findsNothing);
    await _tapVisible(tester, find.byKey(planSegmentKey('gym-cardio', 3)));
    expect(find.text('Rs 7,920'), findsOneWidget);
    // Struck original and per-month price for the same plan.
    expect(find.text('Rs 9,000'), findsOneWidget);
    expect(find.text('Rs 2,640 / month'), findsOneWidget);
    expect(find.text('12% off'), findsWidgets);
  });

  testWidgets('the 12-month Gym + Cardio plan is marked Best value', (
    tester,
  ) async {
    await _pump(tester);
    await _tapVisible(tester, find.byKey(planSegmentKey('gym-cardio', 12)));
    expect(find.text('Best value'), findsOneWidget);
    await _tapVisible(tester, find.byKey(planSegmentKey('gym-cardio', 1)));
    expect(find.text('Best value'), findsNothing);
  });

  testWidgets('the language toggle switches feed and chrome to Nepali', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Gym + Cardio'), findsOneWidget);

    await tester.tap(find.byKey(languageToggleKey('ne')));
    await tester.pumpAndSettle();

    expect(find.text('जिम + कार्डियो'), findsOneWidget);
    expect(find.text('Gym + Cardio'), findsNothing);
    // Chrome follows: the Log in label matches the login screen's wording.
    expect(find.text('साइन इन'), findsOneWidget);
    // Persisted for the next launch and the member app.
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('locale_override'), 'ne');

    await tester.tap(find.byKey(languageToggleKey('en')));
    await tester.pumpAndSettle();
    expect(find.text('Gym + Cardio'), findsOneWidget);
  });

  testWidgets('Nepali prices use Devanagari digits', (tester) async {
    await _pump(tester, locale: const Locale('ne'));
    await _tapVisible(tester, find.byKey(planSegmentKey('gym-cardio', 3)));
    expect(find.text('रु ७,९२०'), findsOneWidget);
  });

  testWidgets('tapping Log in goes to /login', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.text('login page'), findsOneWidget);
  });

  testWidgets('Book a visit goes to /welcome/book', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Book a visit'));
    await tester.pumpAndSettle();
    expect(find.text('book page'), findsOneWidget);
  });

  testWidgets('Call and WhatsApp open the feed numbers', (tester) async {
    final _Harness h = await _pump(tester);
    await tester.tap(find.byKey(welcomeCallKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(welcomeWhatsAppKey));
    await tester.pumpAndSettle();
    expect(h.launched, <Uri>[
      Uri.parse('tel:${_bundled.gym.phoneE164}'),
      Uri.parse(_bundled.gym.whatsappHref),
    ]);
  });

  testWidgets('a link that will not open says so', (tester) async {
    final _Harness h = await _pump(tester);
    h.launchResult = false;
    await tester.tap(find.byKey(welcomeCallKey));
    await tester.pump();
    expect(find.text("Couldn't open that. Please try again."), findsOneWidget);
  });

  testWidgets('while content loads: skeleton, never an error', (
    tester,
  ) async {
    final StreamController<MarketingContent> never =
        StreamController<MarketingContent>();
    addTearDown(never.close);
    await _pump(tester, content: never.stream, settle: false);
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Book a visit'), findsOneWidget);
    expect(find.text('Gym'), findsNothing);
  });

  for (final (String label, ThemeMode mode, Locale locale) in <(
    String,
    ThemeMode,
    Locale,
  )>[
    ('light English', ThemeMode.light, const Locale('en')),
    ('dark Nepali', ThemeMode.dark, const Locale('ne')),
  ]) {
    testWidgets('renders on a narrow phone without overflow ($label)', (
      tester,
    ) async {
      await _pump(
        tester,
        themeMode: mode,
        locale: locale,
        size: const Size(320, 640),
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -6000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
