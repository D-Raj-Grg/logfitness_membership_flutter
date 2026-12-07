// How a visit day reads: "Wednesday, 9 December" / "बुधबार, डिसेम्बर ९".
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

/// "Today", "Tomorrow", or [formatVisitDate], relative to [today] (a plain
/// date in the gym's timezone).
String visitDayChipLabel(
  AppLocalizations l10n,
  String lang,
  DateTime day,
  DateTime today,
) => switch (day.difference(today).inDays) {
  0 => l10n.welcomeToday,
  1 => l10n.welcomeTomorrow,
  _ => formatVisitDate(l10n, lang, day),
};
