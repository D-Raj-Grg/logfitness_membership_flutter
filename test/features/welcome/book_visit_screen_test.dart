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
import 'package:logfitness_membership_flutter/features/welcome/visit_booked_screen.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_clock.dart';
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
  _FakeRepo({VisitDaysResult? days, this.answer})
    : daysAnswers = <Object>[?days];

  /// Answers for successive [fetchDays] calls: a [VisitDaysResult] or a
  /// [Completer] of one. When it runs out, every call answers [_days].
  final List<Object> daysAnswers;
  int daysCalls = 0;
  VisitRequestResult? answer;
  Completer<VisitRequestResult>? gate;
  final List<Map<String, Object?>> requests = <Map<String, Object?>>[];

  @override
  Future<VisitDaysResult> fetchDays() {
    daysCalls++;
    if (daysAnswers.isEmpty) {
      return Future<VisitDaysResult>.value(VisitDaysOk(_days));
    }
    final Object next = daysAnswers.removeAt(0);
    return next is Completer<VisitDaysResult>
        ? next.future
        : Future<VisitDaysResult>.value(next as VisitDaysResult);
  }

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
  Map<String, Object> prefs = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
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

/// The tile for [day] reports itself selected (or not) to accessibility.
void _expectSelected(WidgetTester tester, DateTime day, bool selected) =>
    expect(
      tester.getSemantics(_dayChip(day)),
      selected
          ? containsSemantics(isSelected: true)
          : isNot(containsSemantics(isSelected: true)),
    );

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
    // Later days are short tiles: weekday, number, month.
    expect(
      find.descendant(of: _dayChip(_d(9)), matching: find.text('Wed')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _dayChip(_d(9)), matching: find.text('9')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _dayChip(_d(9)), matching: find.text('Dec')),
      findsOneWidget,
    );
    // The first nine days are tiles; Saturday the 12th was not returned.
    for (final DateTime day in _days.take(9)) {
      expect(_dayChip(day), findsOneWidget);
    }
    expect(_dayChip(_d(12)), findsNothing);
    expect(_dayChip(_d(17)), findsNothing);

    // The rest are behind "More days".
    await tester.tap(find.byKey(bookVisitMoreDaysKey));
    await tester.pumpAndSettle();
    for (final DateTime day in _days.skip(9)) {
      expect(find.byKey(visitMoreDayKey(day)), findsOneWidget);
    }
    expect(find.byKey(visitMoreDayKey(_d(19))), findsNothing);
    await tester.tap(find.byKey(visitMoreDayKey(_d(20))));
    await tester.pumpAndSettle();

    // The picked later day now shows as a selected tile.
    _expectSelected(tester, _d(20), true);
    _expectSelected(tester, _d(9), false);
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

  testWidgets('interest offers the PT packages too, by English name', (
    tester,
  ) async {
    final _FakeRepo repo = _FakeRepo();
    await _pump(tester, repo);
    await _fillValid(tester);
    final MarketingTier pt = _bundled.pricing.training.first;
    expect(pt.name.en, 'Dedicated Fitness Trainer');

    await tester.tap(find.byKey(bookVisitInterestKey));
    await tester.pumpAndSettle();
    // Memberships and PT packages are both in the list.
    expect(find.text(_bundled.pricing.tiers.first.name.en), findsWidgets);
    expect(find.text(pt.name.en), findsOneWidget);
    await tester.tap(find.text(pt.name.en));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(bookVisitSubmitKey));
    await tester.pumpAndSettle();

    expect(repo.requests.single['interest'], pt.name.en);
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

  testWidgets('Nepali day tiles: आज, भोलि, then short weekday + Devanagari', (
    tester,
  ) async {
    await _pump(tester, _FakeRepo(), locale: const Locale('ne'));
    expect(find.text('आज'), findsOneWidget);
    expect(find.text('भोलि'), findsOneWidget);
    for (final String line in <String>['बुध', '९', 'डिसे']) {
      expect(
        find.descendant(of: _dayChip(_d(9)), matching: find.text(line)),
        findsOneWidget,
      );
    }
    // Screen readers get the full date.
    expect(
      tester.getSemantics(_dayChip(_d(9))),
      containsSemantics(label: 'बुधबार, डिसेम्बर ९'),
    );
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

  testWidgets('a 150-grapheme Devanagari note books', (tester) async {
    final _FakeRepo repo = _FakeRepo();
    await _pump(tester, repo);
    await _fillValid(tester);
    final String note = 'कि' * 150; // 300 code points
    await tester.enterText(find.byKey(bookVisitNoteKey), note);
    await tester.pump();
    expect(_submitEnabled(tester), isTrue);
    await tester.tap(find.byKey(bookVisitSubmitKey));
    await tester.pumpAndSettle();

    final String sent = repo.requests.single['note']! as String;
    expect(sent.runes.length, lessThanOrEqualTo(visitNoteMaxLength));
    expect(note.startsWith(sent), isTrue);
    expect(find.byType(VisitBookedScreen), findsOneWidget);
  });

  testWidgets('the name field stops at the code-point limit', (tester) async {
    await _pump(tester, _FakeRepo());
    await tester.enterText(find.byKey(bookVisitNameKey), 'कि' * 100);
    await tester.pump();
    final TextField field = tester.widget<TextField>(
      find.byKey(bookVisitNameKey),
    );
    expect(
      field.controller!.text.runes.length,
      lessThanOrEqualTo(visitNameMaxLength),
    );
  });

  for (final (String typed, String label) in <(String, String)>[
    ('+977 9812345678', '+977'),
    ('9779812345678', '977'),
    ('009779812345678', '00977'),
    ('981-234-5678', 'dashes'),
    ('981 234 5678', 'spaces'),
  ]) {
    testWidgets('a pasted number with $label becomes the ten digits', (
      tester,
    ) async {
      final _FakeRepo repo = _FakeRepo();
      await _pump(tester, repo);
      await tester.enterText(find.byKey(bookVisitNameKey), 'Ram Thapa');
      await tester.enterText(find.byKey(bookVisitPhoneKey), typed);
      await tester.tap(_dayChip(_d(9)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(bookVisitSubmitKey));
      await tester.pumpAndSettle();
      expect(repo.requests.single['phone'], '9812345678');
    });
  }

  testWidgets('retrying the days shows loading, then the days', (tester) async {
    final Completer<VisitDaysResult> second = Completer<VisitDaysResult>();
    final _FakeRepo repo = _FakeRepo(
      days: const VisitDaysFailed(AppFailure(FailureKind.offline, 'offline')),
    )..daysAnswers.add(second);
    await _pump(tester, repo);

    await tester.tap(find.byKey(bookVisitDaysRetryKey));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(bookVisitDaysRetryKey), findsNothing);

    second.complete(VisitDaysOk(_days));
    await tester.pumpAndSettle();
    expect(_dayChip(_d(9)), findsOneWidget);
  });

  testWidgets('invalid because the day went away: says so and clears it', (
    tester,
  ) async {
    final _FakeRepo repo = _FakeRepo(answer: const VisitInvalid())
      ..daysAnswers.addAll(<VisitDaysResult>[
        VisitDaysOk(_days),
        VisitDaysOk(<DateTime>[
          for (final DateTime d in _days)
            if (d != _d(9)) d,
        ]),
      ]);
    await _pump(tester, repo);
    await _fillValid(tester);
    await tester.tap(find.byKey(bookVisitSubmitKey));
    await tester.pumpAndSettle();

    expect(repo.daysCalls, 2);
    expect(find.textContaining('no longer available'), findsOneWidget);
    expect(_dayChip(_d(9)), findsNothing);
    expect(_submitEnabled(tester), isFalse);
  });

  testWidgets('picking a day clears the "no longer available" error', (
    tester,
  ) async {
    final _FakeRepo repo = _FakeRepo(answer: const VisitInvalid())
      ..daysAnswers.addAll(<VisitDaysResult>[
        VisitDaysOk(_days),
        VisitDaysOk(<DateTime>[
          for (final DateTime d in _days)
            if (d != _d(9)) d,
        ]),
      ]);
    await _pump(tester, repo);
    await _fillValid(tester);
    await tester.tap(find.byKey(bookVisitSubmitKey));
    await tester.pumpAndSettle();
    expect(find.textContaining('no longer available'), findsOneWidget);

    await tester.tap(_dayChip(_d(10)));
    await tester.pumpAndSettle();

    expect(find.textContaining('no longer available'), findsNothing);
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets('invalid with the day still offered: check your details', (
    tester,
  ) async {
    await _pump(tester, _FakeRepo(answer: const VisitInvalid()));
    await _fillValid(tester);
    await tester.tap(find.byKey(bookVisitSubmitKey));
    await tester.pumpAndSettle();

    expect(find.textContaining('check your name'), findsOneWidget);
    _expectSelected(tester, _d(9), true);
  });

  testWidgets('an upcoming booking is mentioned, and booking still works', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeRepo(),
      prefs: <String, Object>{kVisitBookedOnKey: '2026-12-08'},
    );
    expect(
      find.text("You're already booked for Tuesday, 8 December."),
      findsOneWidget,
    );
    await _fillValid(tester);
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets('a past booking is not mentioned', (tester) async {
    await _pump(
      tester,
      _FakeRepo(),
      prefs: <String, Object>{kVisitBookedOnKey: '2026-12-01'},
    );
    expect(find.textContaining('already booked'), findsNothing);
  });
}
