import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:logfitness_membership_flutter/app/router.dart';
import 'package:logfitness_membership_flutter/app/theme.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content_repository.dart';
import 'package:logfitness_membership_flutter/data/visit/visit_repository.dart';
import 'package:logfitness_membership_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_membership_flutter/features/welcome/book_visit_screen.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/features/welcome/open_now.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/hero_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/visit_booked_screen.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

final MarketingContent _bundled = parseMarketingContent(
  jsonDecode(File(kMarketingBundledAsset).readAsStringSync()),
)!;

/// 2026-12-07 (a Monday) 10:00 in Kathmandu.
final DateTime _mondayMorning = DateTime.utc(
  2026,
  12,
  7,
  10,
).subtract(kathmanduOffset);

DateTime _d(int day) => DateTime.utc(2026, 12, day);

/// Today, tomorrow, then ten more days with Saturdays (12th, 19th) left out,
/// as the endpoint answers.
final List<DateTime> _days = <DateTime>[
  for (final int d in <int>[7, 8, 9, 10, 11, 13, 14, 15, 16, 17, 18, 20]) _d(d),
];

class _FakeRepo implements VisitRepository {
  _FakeRepo({VisitDaysResult? days, this.answer}) : _daysResult = days;

  final VisitDaysResult? _daysResult;
  VisitRequestResult? answer;
  Completer<VisitRequestResult>? gate;
  final List<Map<String, Object?>> requests = <Map<String, Object?>>[];

  @override
  Future<VisitDaysResult> fetchDays() async =>
      _daysResult ?? VisitDaysOk(_days);

  @override
  Future<VisitRequestResult> requestVisit({
    required String fullName,
    required String phone,
    required DateTime visitOn,
    String? interest,
    String? note,
  }) {
    requests.add(<String, Object?>{
      'full_name': fullName,
      'phone': phone,
      'visit_on': visitOn,
      'interest': interest,
      'note': note,
    });
    if (gate != null) {
      return gate!.future;
    }
    return Future<VisitRequestResult>.value(answer ?? VisitRequested(visitOn));
  }
}

Future<List<Uri>> _pump(
  WidgetTester tester,
  _FakeRepo repo, {
  Locale locale = const Locale('en'),
  Size size = const Size(400, 1400),
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final List<Uri> launched = <Uri>[];
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final GoRouter router = GoRouter(
    initialLocation: AppRoutes.bookVisit,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const Text('home page'),
        routes: <RouteBase>[
          GoRoute(
            path: 'book',
            builder: (context, state) => const BookVisitScreen(),
          ),
          GoRoute(
            path: 'booked',
            builder: (context, state) => VisitBookedScreen(
              day: parseVisitDay(state.uri.queryParameters['day']),
            ),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        visitRepositoryProvider.overrideWithValue(repo),
        marketingContentProvider.overrideWith(
          (ref) => Stream<MarketingContent>.value(_bundled),
        ),
        welcomeClockProvider.overrideWithValue(() => _mondayMorning),
        externalLauncherProvider.overrideWithValue((Uri uri) async {
          launched.add(uri);
          return true;
        }),
      ],
      child: MaterialApp.router(
        theme: appLightTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return launched;
}

Finder _dayChip(DateTime day) => find.byKey(visitDayKey(day));

bool _submitEnabled(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(bookVisitSubmitKey)).onPressed !=
    null;

Future<void> _fillValid(WidgetTester tester) async {
  await tester.enterText(find.byKey(bookVisitNameKey), 'Ram Thapa');
  await tester.enterText(find.byKey(bookVisitPhoneKey), '9812345678');
  await tester.tap(_dayChip(_d(9)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('submit waits for a name, a valid phone and a day', (
    tester,
  ) async {
    await _pump(tester, _FakeRepo());
    expect(_submitEnabled(tester), isFalse);

    await tester.enterText(find.byKey(bookVisitNameKey), 'Ram Thapa');
    await tester.pump();
    expect(_submitEnabled(tester), isFalse);

    await tester.enterText(find.byKey(bookVisitPhoneKey), '8812345678');
    await tester.tap(_dayChip(_d(9)));
    await tester.pumpAndSettle();
    expect(_submitEnabled(tester), isFalse, reason: 'phone must start with 9');

    await tester.enterText(find.byKey(bookVisitPhoneKey), '9812345678');
    await tester.pump();
    expect(_submitEnabled(tester), isTrue);

    await tester.enterText(find.byKey(bookVisitNameKey), '   ');
    await tester.pump();
    expect(_submitEnabled(tester), isFalse, reason: 'blank name');
  });

  testWidgets('only the days the endpoint returned can be picked', (
    tester,
  ) async {
    await _pump(tester, _FakeRepo());

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('Wednesday, 9 December'), findsOneWidget);
    // The first seven days are chips; Saturday the 12th was not returned.
    for (final DateTime day in _days.take(7)) {
      expect(_dayChip(day), findsOneWidget);
    }
    expect(_dayChip(_d(12)), findsNothing);
    expect(_dayChip(_d(16)), findsNothing);

    // The rest are behind "More days".
    await tester.tap(find.byKey(bookVisitMoreDaysKey));
    await tester.pumpAndSettle();
    for (final DateTime day in _days.skip(7)) {
      expect(find.byKey(visitMoreDayKey(day)), findsOneWidget);
    }
    expect(find.byKey(visitMoreDayKey(_d(19))), findsNothing);
    await tester.tap(find.byKey(visitMoreDayKey(_d(20))));
    await tester.pumpAndSettle();

    // The picked later day now shows as a selected chip.
    final ChoiceChip chip = tester.widget<ChoiceChip>(_dayChip(_d(20)));
    expect(chip.selected, isTrue);
  });

  testWidgets(
    'a booking goes to the booked screen with the day, and is noted',
    (tester) async {
      final _FakeRepo repo = _FakeRepo();
      await _pump(tester, repo);
      await _fillValid(tester);
      await tester.enterText(find.byKey(bookVisitNoteKey), 'Evening is best');
      await tester.tap(find.byKey(bookVisitSubmitKey));
      await tester.pumpAndSettle();

      expect(repo.requests, hasLength(1));
      expect(repo.requests.single['phone'], '9812345678');
      expect(repo.requests.single['full_name'], 'Ram Thapa');
      expect(repo.requests.single['visit_on'], _d(9));
      expect(repo.requests.single['note'], 'Evening is best');

      expect(find.byType(VisitBookedScreen), findsOneWidget);
      expect(find.textContaining('Wednesday, 9 December'), findsOneWidget);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(kVisitBookedOnKey), '2026-12-09');
    },
  );

  testWidgets('interest stores the English tier name', (tester) async {
    final _FakeRepo repo = _FakeRepo();
    await _pump(tester, repo);
    await _fillValid(tester);
    final MarketingTier tier = _bundled.pricing.tiers.first;

    await tester.tap(find.byKey(bookVisitInterestKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tier.name.en).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(bookVisitSubmitKey));
    await tester.pumpAndSettle();

    expect(repo.requests.single['interest'], tier.name.en);
  });

  testWidgets('rate limited says try again later and stays on the form', (
    tester,
  ) async {
    await _pump(tester, _FakeRepo(answer: const VisitRateLimited()));
    await _fillValid(tester);
    await tester.tap(find.byKey(bookVisitSubmitKey));
    await tester.pumpAndSettle();

    expect(find.textContaining('try again later'), findsOneWidget);
    expect(find.byType(BookVisitScreen), findsOneWidget);
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets('offline says so', (tester) async {
    await _pump(
      tester,
      _FakeRepo(
        answer: const VisitFailed(AppFailure(FailureKind.offline, 'offline')),
      ),
    );
    await _fillValid(tester);
    await tester.tap(find.byKey(bookVisitSubmitKey));
    await tester.pumpAndSettle();

    expect(find.textContaining('No connection'), findsOneWidget);
  });

  testWidgets('tapping submit twice sends one request', (tester) async {
    final _FakeRepo repo = _FakeRepo()..gate = Completer<VisitRequestResult>();
    await _pump(tester, repo);
    await _fillValid(tester);

    await tester.tap(find.byKey(bookVisitSubmitKey));
    await tester.tap(find.byKey(bookVisitSubmitKey), warnIfMissed: false);
    await tester.pump();
    expect(repo.requests, hasLength(1));

    repo.gate!.complete(VisitRequested(_d(9)));
    await tester.pumpAndSettle();
    expect(repo.requests, hasLength(1));
    expect(find.byType(VisitBookedScreen), findsOneWidget);
  });

  testWidgets('days that fail to load offer a retry', (tester) async {
    await _pump(
      tester,
      _FakeRepo(
        days: const VisitDaysFailed(AppFailure(FailureKind.offline, 'offline')),
      ),
    );
    expect(find.byKey(bookVisitDaysRetryKey), findsOneWidget);
    expect(_submitEnabled(tester), isFalse);
  });

  testWidgets('Nepali day chips: आज, भोलि, then weekday + Devanagari date', (
    tester,
  ) async {
    await _pump(tester, _FakeRepo(), locale: const Locale('ne'));
    expect(find.text('आज'), findsOneWidget);
    expect(find.text('भोलि'), findsOneWidget);
    expect(find.text('बुधबार, डिसेम्बर ९'), findsOneWidget);
  });

  testWidgets('fits a 320px phone in Nepali at 2x text', (tester) async {
    await _pump(
      tester,
      _FakeRepo(),
      locale: const Locale('ne'),
      size: const Size(320, 3000),
      textScaler: const TextScaler.linear(2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the booked screen offers Call and WhatsApp and goes home', (
    tester,
  ) async {
    final List<Uri> launched = await _pump(tester, _FakeRepo());
    await _fillValid(tester);
    await tester.tap(find.byKey(bookVisitSubmitKey));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(visitBookedCallKey));
    await tester.tap(find.byKey(visitBookedWhatsAppKey));
    await tester.pumpAndSettle();
    expect(launched, <Uri>[
      Uri.parse('tel:${_bundled.gym.phoneE164}'),
      Uri.parse(_bundled.gym.whatsappHref),
    ]);

    await tester.tap(find.byKey(visitBookedDoneKey));
    await tester.pumpAndSettle();
    expect(find.text('home page'), findsOneWidget);
  });
}
