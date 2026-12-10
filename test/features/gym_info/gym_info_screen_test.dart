import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/app/theme.dart';
import 'package:logfitness_membership_flutter/data/attendance_calendar/attendance_calendar_repository.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content_repository.dart';
import 'package:logfitness_membership_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_membership_flutter/features/gym_info/gym_info_screen.dart';
import 'package:logfitness_membership_flutter/features/welcome/external_link.dart';
import 'package:logfitness_membership_flutter/features/welcome/language_toggle.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/plans_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/sections/reviews_section.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_clock.dart';
import 'package:logfitness_membership_flutter/features/welcome/welcome_screen.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

final MarketingContent _content = parseMarketingContent(
  jsonDecode(File(kMarketingBundledAsset).readAsStringSync()),
)!;

/// Holidays by plain date, answered the way `my_attendance_calendar` does: the
/// name is on the day even while its status is still `none` (today or later).
class _Calendar implements AttendanceCalendarRepository {
  _Calendar(this.holidays);

  /// Null makes every read fail.
  final Map<DateTime, String>? holidays;

  @override
  Future<AttendanceCalendar> month(YearMonth month) async {
    final Map<DateTime, String>? known = holidays;
    if (known == null) {
      throw const AppFailure(FailureKind.offline, 'offline');
    }
    return AttendanceCalendar(
      today: DateTime.utc(month.year, month.month),
      days: <AttendanceDay>[
        for (int d = 1; d <= month.daysInMonth; d++)
          AttendanceDay(
            date: DateTime.utc(month.year, month.month, d),
            status: AttendanceDayStatus.none,
            label: known[DateTime.utc(month.year, month.month, d)],
          ),
      ],
    );
  }
}

DateTime _day(int month, int day) => DateTime.utc(2026, month, day);

/// Sunday 2026-12-06 10:00 in Kathmandu.
final DateTime _sundayMorning = DateTime.utc(2026, 12, 6, 4, 15);

Future<List<Uri>> _pump(
  WidgetTester tester, {
  Stream<MarketingContent>? feed,
  Locale locale = const Locale('en'),
  Size size = const Size(400, 6000),
  DateTime? now,
  Map<DateTime, String>? holidays = const <DateTime, String>{},
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final List<Uri> launched = <Uri>[];

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        marketingContentProvider.overrideWith(
          (ref) => feed ?? Stream<MarketingContent>.value(_content),
        ),
        welcomeClockProvider.overrideWithValue(() => now ?? _sundayMorning),
        attendanceCalendarRepositoryProvider.overrideWithValue(
          _Calendar(holidays),
        ),
        externalLauncherProvider.overrideWithValue((Uri uri) async {
          launched.add(uri);
          return true;
        }),
      ],
      child: MaterialApp(
        theme: appLightTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const GymInfoScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return launched;
}

void _expectNothingForVisitors() {
  expect(find.byKey(welcomeLogInKey), findsNothing);
  expect(find.byKey(welcomeBookVisitKey), findsNothing);
  expect(find.byKey(welcomeBookedBannerKey), findsNothing);
  expect(find.text('Sign in'), findsNothing);
  expect(find.text('Book a visit'), findsNothing);
  expect(find.byType(LanguageToggle), findsNothing);
  expect(find.byType(ReviewsSection), findsNothing);
  expect(find.text(_content.gym.tagline.en), findsNothing);
  for (final MarketingFee fee in _content.pricing.fees) {
    expect(find.text(fee.label.en), findsNothing);
  }
}

void main() {
  testWidgets('shows hours, contact, programs and address; nothing for '
      'visitors', (tester) async {
    await _pump(tester);

    expect(find.text('Gym info'), findsOneWidget);
    expect(find.text(_content.gym.hours.display.en), findsOneWidget);
    expect(find.text('Saturday closed'), findsOneWidget);
    expect(find.byKey(gymInfoCallKey), findsOneWidget);
    expect(find.byKey(gymInfoWhatsAppKey), findsOneWidget);
    expect(find.byKey(gymInfoDirectionsKey), findsOneWidget);
    expect(find.text(_content.programs.first.name.en), findsOneWidget);
    expect(find.text(_content.shop.first.name.en), findsOneWidget);
    expect(find.text(_content.gym.address.en), findsOneWidget);
    expect(find.text('Instagram'), findsOneWidget);
    _expectNothingForVisitors();
  });

  testWidgets('shows plan and training prices from the feed, asks to confirm '
      'at the desk, and no joining fees', (tester) async {
    await _pump(tester);

    expect(find.byType(PlansSection), findsOneWidget);
    // Gym + Cardio opens on 3 months.
    expect(find.text('Rs 7,920'), findsOneWidget);
    expect(find.text(_content.pricing.training.first.name.en), findsOneWidget);
    expect(
      find.text('Please confirm the price at the front desk before paying.'),
      findsOneWidget,
    );
    _expectNothingForVisitors();
  });

  testWidgets('an unavailable feed says so instead of loading forever', (
    tester,
  ) async {
    await _pump(tester, feed: Stream<MarketingContent>.error(StateError('x')));

    expect(
      find.text(
        "Gym info isn't available right now. Please ask at the front desk.",
      ),
      findsOneWidget,
    );
    expect(find.byType(PlansSection), findsNothing);
  });

  testWidgets('Call, WhatsApp and Directions open outside the app', (
    tester,
  ) async {
    final List<Uri> launched = await _pump(tester);
    await tester.tap(find.byKey(gymInfoCallKey));
    await tester.tap(find.byKey(gymInfoWhatsAppKey));
    await tester.tap(find.byKey(gymInfoDirectionsKey));
    await tester.pump();

    expect(launched, <Uri>[
      Uri.parse('tel:${_content.gym.phoneE164}'),
      Uri.parse(_content.gym.whatsappHref),
      Uri.parse(_content.gym.mapsHref),
    ]);
  });

  testWidgets('a holiday today is closed, named, with no closing time', (
    tester,
  ) async {
    await _pump(tester, holidays: <DateTime, String>{_day(12, 6): 'Tihar'});

    expect(find.text('Closed now'), findsOneWidget);
    expect(find.text('Open now'), findsNothing);
    expect(find.text('Holiday: Tihar'), findsOneWidget);
    expect(find.textContaining('Closes at'), findsNothing);
    expect(find.text('Opens tomorrow at 5:00 AM'), findsOneWidget);
    expect(find.textContaining('holidays may differ'), findsNothing);
  });

  testWidgets('a holiday tomorrow is not announced as an opening', (
    tester,
  ) async {
    await _pump(
      tester,
      holidays: <DateTime, String>{_day(12, 6): 'Tihar', _day(12, 7): 'Tihar'},
    );

    expect(find.textContaining('Opens tomorrow'), findsNothing);
    expect(find.text('Opens Tuesday at 5:00 AM'), findsOneWidget);
  });

  testWidgets('a holiday on the first of next month is seen', (tester) async {
    await _pump(
      tester,
      // Thursday 2026-12-31 22:00 in Kathmandu.
      now: DateTime.utc(2026, 12, 31, 16, 15),
      holidays: <DateTime, String>{DateTime.utc(2027): 'New Year'},
    );

    expect(find.textContaining('Opens tomorrow'), findsNothing);
    expect(find.textContaining('Opens Sunday'), findsOneWidget);
  });

  testWidgets('without holiday data the status says it is regular hours', (
    tester,
  ) async {
    await _pump(tester, holidays: null);
    expect(
      find.text('Based on regular hours; holidays may differ.'),
      findsOneWidget,
    );
  });

  testWidgets('the regular-hours note is in Nepali too', (tester) async {
    await _pump(tester, holidays: null, locale: const Locale('ne'));
    expect(
      find.text('नियमित समय अनुसार; बिदामा फरक हुन सक्छ।'),
      findsOneWidget,
    );
  });

  testWidgets('Nepali on a narrow phone lays out without overflow', (
    tester,
  ) async {
    await _pump(
      tester,
      locale: const Locale('ne'),
      size: const Size(320, 6000),
    );
    expect(find.text('जिमको जानकारी'), findsOneWidget);
    expect(find.text('रु ७,९२०'), findsOneWidget);
    expect(
      find.text('पैसा तिर्नुअघि फ्रन्ट डेस्कमा मूल्य पक्का गर्नुहोस्।'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
