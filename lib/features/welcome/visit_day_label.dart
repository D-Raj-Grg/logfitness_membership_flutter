// How a visit day reads: "Wednesday, 9 December" / "बुधबार, डिसेम्बर ९", and
// the three lines of a day tile ("Thu" / "10" / "Dec").
import 'package:logfitness_membership_flutter/features/welcome/open_now.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const List<String> _weekdayKeys = <String>[
  'sun',
  'mon',
  'tue',
  'wed',
  'thu',
  'fri',
  'sat',
];

/// A plain date (UTC midnight) as weekday + date, in [lang] (Nepali gets
/// Devanagari digits).
String formatVisitDate(AppLocalizations l10n, String lang, DateTime day) =>
    l10n.welcomeVisitDate(
      l10n.welcomeWeekday(_weekdayKeys[feedWeekday(day)]),
      localDigits('${day.day}', lang),
      'm${day.month}',
    );

/// The top line of a day tile: "Today", "Tomorrow", or the short weekday
/// ("Thu" / "बिही"), relative to [today] (a plain date in the gym's
/// timezone).
String visitDayTileWeekday(
  AppLocalizations l10n,
  DateTime day,
  DateTime today,
) => switch (day.difference(today).inDays) {
  0 => l10n.welcomeToday,
  1 => l10n.welcomeTomorrow,
  _ => l10n.welcomeWeekdayShort(_weekdayKeys[feedWeekday(day)]),
};

/// The big number on a day tile, in local digits ("10" / "१०").
String visitDayTileNumber(String lang, DateTime day) =>
    localDigits('${day.day}', lang);

/// The bottom line of a day tile: the short month ("Dec" / "डिसे").
String visitDayTileMonth(AppLocalizations l10n, DateTime day) =>
    l10n.welcomeMonthShort('m${day.month}');
