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
import 'package:logfitness_membership_flutter/data/visit/visit_repository.dart';
import 'package:logfitness_membership_flutter/features/common/skeleton_box.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/features/welcome/language_toggle.dart';
import 'package:logfitness_membership_flutter/features/welcome/open_now.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/hero_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/plans_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_clock.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_screen.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The bundled snapshot, read straight off disk (the same file the app ships).
final MarketingContent _bundled = parseMarketingContent(
  jsonDecode(File(kMarketingBundledAsset).readAsStringSync()),
)!;

/// A Kathmandu wall-clock time as the UTC instant it is (NPT = UTC+05:45).
DateTime _npt(int y, int m, int d, int h, int min) =>
    DateTime.utc(y, m, d, h, min).subtract(kathmanduOffset);

// 2026-12-06 is a Sunday, 2026-12-11 a Friday, 2026-12-12 a Saturday.
final DateTime _sundayMorning = _npt(2026, 12, 6, 10, 0);
final DateTime _fridayNight = _npt(2026, 12, 11, 22, 0);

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
  DateTime? now,
  TextScaler textScaler = TextScaler.noScaling,
  Map<String, Object> prefs = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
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
        // Pinned: the open/closed pill must not depend on when tests run.
        welcomeClockProvider.overrideWithValue(() => now ?? _sundayMorning),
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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child!,
          ),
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
  testWidgets('shows Sign in, Book a visit and the four tier names', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Book a visit'), findsOneWidget);
    for (final String name in <String>[
      'Gym',
      'Gym + Cardio',
      'Dance / Zumba',
      'Gym + Dance + Zumba',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    // Cards open on the 3-month term: Gym + Cardio 3 months.
    expect(find.text('Rs 7,920'), findsOneWidget);
    expect(find.text('Rs 25,200'), findsNothing);
    // Hero tagline from the feed.
    expect(find.text('Train hard. Wear it louder.'), findsOneWidget);
  });

  testWidgets('selecting 3 months on Gym + Cardio shows Rs 7,920', (
    tester,
  ) async {
    await _pump(tester);
    await _tapVisible(tester, find.byKey(planSegmentKey('gym-cardio', 1)));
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
    // Chrome follows: the Sign in label matches the login screen's wording.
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

  testWidgets('tapping Sign in goes to /login', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Sign in'));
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

  testWidgets('while content loads: skeleton, never an error', (tester) async {
    final StreamController<MarketingContent> never =
        StreamController<MarketingContent>();
    addTearDown(never.close);
    await _pump(tester, content: never.stream, settle: false);
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Book a visit'), findsOneWidget);
    expect(find.text('Gym'), findsNothing);
  });

  // Friday night: the hero shows its longest detail ("Opens Sunday at ...",
  // Nepali "आइतबार बिहान ५:०० मा खुल्छ"), and Saturday is the next day.
  for (final (String label, ThemeMode mode, Locale locale, double scale)
      in <(String, ThemeMode, Locale, double)>[
        ('light English', ThemeMode.light, const Locale('en'), 1),
        ('dark Nepali', ThemeMode.dark, const Locale('ne'), 1),
        ('Nepali at 2x text', ThemeMode.light, const Locale('ne'), 2),
      ]) {
    testWidgets('renders on a 320px phone without overflow ($label)', (
      tester,
    ) async {
      await _pump(
        tester,
        themeMode: mode,
        locale: locale,
        size: const Size(320, 640),
        now: _fridayNight,
        textScaler: TextScaler.linear(scale),
      );
      expect(tester.takeException(), isNull);
      // App bar: toggle and the sign-in label both on screen.
      expect(find.byKey(languageToggleKey('ne')).hitTestable(), findsOneWidget);
      expect(find.byKey(welcomeLogInKey).hitTestable(), findsOneWidget);
      for (int i = 0; i < 12; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'after scroll $i');
      }
    });
  }

  testWidgets('the hero shows the pinned open state', (tester) async {
    await _pump(tester);
    expect(find.text('Open now'), findsOneWidget);
    expect(find.text('Closes at 9:15 PM'), findsOneWidget);
  });

  testWidgets('the hero says when it opens after closing (Nepali)', (
    tester,
  ) async {
    await _pump(tester, locale: const Locale('ne'), now: _fridayNight);
    expect(find.text('अहिले बन्द छ'), findsOneWidget);
    expect(find.text('आइतबार बिहान ५:०० मा खुल्छ'), findsOneWidget);
  });

  testWidgets('language toggle segments are at least 44 x 44', (tester) async {
    await _pump(tester);
    for (final String code in <String>['en', 'ne']) {
      final Size size = tester.getSize(find.byKey(languageToggleKey(code)));
      expect(size.width, greaterThanOrEqualTo(44), reason: code);
      expect(size.height, greaterThanOrEqualTo(44), reason: code);
    }
  });

  testWidgets('Sign in is a button; the language pill is smaller, level', (
    tester,
  ) async {
    await _pump(tester);
    final Finder signIn = find.byKey(welcomeLogInKey);
    expect(
      find.descendant(of: signIn, matching: find.byIcon(Icons.login_rounded)),
      findsOneWidget,
    );
    // Hit area: at least 44 tall (padded tap target).
    expect(tester.getSize(signIn).height, greaterThanOrEqualTo(44));
    // Drawn height: the button's Material matches the toggle's track.
    final Finder signInSurface = find
        .descendant(of: signIn, matching: find.byType(Material))
        .first;
    expect(tester.getSize(signInSurface).height, kWelcomeBarControlHeight);
    final Finder track = find
        .descendant(
          of: find.byType(LanguageToggle),
          matching: find.byType(DecoratedBox),
        )
        .first;
    // The pill is drawn small (hit area is invisible padding) and never
    // taller than Sign in.
    expect(tester.getSize(track).height, kLanguageToggleHeight);
    expect(kLanguageToggleHeight, lessThanOrEqualTo(kWelcomeBarControlHeight));
    // Vertically centred on the same line.
    expect(
      tester.getCenter(signInSurface).dy,
      moreOrLessEquals(tester.getCenter(track).dy, epsilon: 0.5),
    );
  });

  group('booked-visit banner', () {
    testWidgets('shows an upcoming booking', (tester) async {
      await _pump(
        tester,
        prefs: <String, Object>{kVisitBookedOnKey: '2026-12-08'},
      );
      expect(find.byKey(welcomeBookedBannerKey), findsOneWidget);
      expect(
        find.text("You're booked for Tuesday, 8 December"),
        findsOneWidget,
      );
    });

    testWidgets('still shows on the booked day itself', (tester) async {
      await _pump(
        tester,
        prefs: <String, Object>{kVisitBookedOnKey: '2026-12-06'},
      );
      expect(find.byKey(welcomeBookedBannerKey), findsOneWidget);
    });

    testWidgets('is gone once the day has passed', (tester) async {
      await _pump(
        tester,
        prefs: <String, Object>{kVisitBookedOnKey: '2026-12-05'},
      );
      expect(find.byKey(welcomeBookedBannerKey), findsNothing);
    });

    testWidgets('is absent with no booking', (tester) async {
      await _pump(tester);
      expect(find.byKey(welcomeBookedBannerKey), findsNothing);
    });

    testWidgets('reads in Nepali with Devanagari digits', (tester) async {
      await _pump(
        tester,
        locale: const Locale('ne'),
        prefs: <String, Object>{kVisitBookedOnKey: '2026-12-08'},
      );
      expect(
        find.text('तपाईंको भिजिट मङ्गलबार, डिसेम्बर ८ का लागि बुक भएको छ'),
        findsOneWidget,
      );
    });
  });

  group('openStateDetail', () {
    const MarketingHours hours = MarketingHours(
      days: <int>[0, 1, 2, 3, 4, 5],
      opens: '05:00',
      closes: '21:15',
      opensMinute: 300,
      closesMinute: 1275,
      display: Bilingual(en: '', ne: ''),
      closedDisplay: Bilingual(en: '', ne: ''),
    );
    final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
    final AppLocalizations ne = lookupAppLocalizations(const Locale('ne'));

    String detail(AppLocalizations l10n, String lang, DateTime now) =>
        openStateDetail(l10n, lang, openStateAt(now, hours), now);

    final List<(String, DateTime, String, String)> cases =
        <(String, DateTime, String, String)>[
          (
            'open now',
            _sundayMorning,
            'Closes at 9:15 PM',
            'राति ९:१५ मा बन्द हुन्छ',
          ),
          (
            'opens later today',
            _npt(2026, 12, 6, 4, 0),
            'Opens at 5:00 AM',
            'बिहान ५:०० मा खुल्छ',
          ),
          (
            'opens tomorrow',
            _npt(2026, 12, 6, 22, 0),
            'Opens tomorrow at 5:00 AM',
            'भोलि बिहान ५:०० मा खुल्छ',
          ),
          (
            'Saturday: opens tomorrow (Sunday)',
            _npt(2026, 12, 12, 10, 0),
            'Opens tomorrow at 5:00 AM',
            'भोलि बिहान ५:०० मा खुल्छ',
          ),
          (
            'Friday night: opens on Sunday, after closed Saturday',
            _fridayNight,
            'Opens Sunday at 5:00 AM',
            'आइतबार बिहान ५:०० मा खुल्छ',
          ),
        ];
    for (final (String name, DateTime now, String enText, String neText)
        in cases) {
      test(name, () {
        expect(detail(en, 'en', now), enText);
        expect(detail(ne, 'ne', now), neText);
      });
    }

    test('no open days: no detail line', () {
      const MarketingHours none = MarketingHours(
        days: <int>[],
        opens: '05:00',
        closes: '21:15',
        opensMinute: 300,
        closesMinute: 1275,
        display: Bilingual(en: '', ne: ''),
        closedDisplay: Bilingual(en: '', ne: ''),
      );
      expect(
        openStateDetail(
          en,
          'en',
          openStateAt(_fridayNight, none),
          _fridayNight,
        ),
        '',
      );
    });
  });
}
