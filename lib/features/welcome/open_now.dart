// "Open now / closed" for the guest home, from the feed's opening hours.
//
// The gym's clock is Asia/Kathmandu, a fixed UTC+05:45 (Nepal has never
// observed DST; see `lib/domain/format/dates.dart`). Times are computed from
// the instant, never from the device's own timezone, so a phone set to
// another zone still sees the gym's real state.
//
// Assumes a gym closes the same day it opens (closes > opens), which is what
// the feed describes; an overnight opening would read as closed.
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';

/// Nepal Standard Time, UTC+05:45.
const Duration kathmanduOffset = Duration(hours: 5, minutes: 45);

/// Whether the gym is open at a given instant. Times carried here are the
/// **Kathmandu wall clock**, tagged UTC so nothing reapplies the device's own
/// zone (read `.hour`, `.minute`, `.weekday` directly).
sealed class OpenState {
  const OpenState();

  const factory OpenState.open(DateTime closesAt) = OpenNow;
  const factory OpenState.closed(DateTime? opensNext) = ClosedNow;
}

final class OpenNow extends OpenState {
  const OpenNow(this.closesAt);

  /// Today's closing time, Kathmandu wall clock.
  final DateTime closesAt;
}

final class ClosedNow extends OpenState {
  const ClosedNow(this.opensNext);

  /// The next opening, Kathmandu wall clock; null if the feed lists no open
  /// days at all.
  final DateTime? opensNext;
}

/// The instant [now] on the Kathmandu wall clock, tagged UTC.
DateTime kathmanduWallClock(DateTime now) => now.toUtc().add(kathmanduOffset);

/// `0 = Sunday ... 6 = Saturday` (the feed's convention) for a wall-clock
/// date.
int feedWeekday(DateTime wall) => wall.weekday % 7;

/// How far ahead the next opening is looked for (a long festival closure).
const int kOpeningSearchDays = 14;

/// Open or closed at [now] (any instant; converted to Kathmandu time). The gym
/// is closed all day on [holidays] (plain dates, UTC midnight).
OpenState openStateAt(
  DateTime now,
  MarketingHours hours, {
  Set<DateTime> holidays = const <DateTime>{},
}) {
  final DateTime wall = kathmanduWallClock(now);
  final DateTime midnight = DateTime.utc(wall.year, wall.month, wall.day);
  final int minute = wall.hour * 60 + wall.minute;

  DateTime at(DateTime day, int minuteOfDay) =>
      day.add(Duration(minutes: minuteOfDay));

  bool opensOn(DateTime day) =>
      hours.days.contains(feedWeekday(day)) && !holidays.contains(day);

  final bool openToday = opensOn(midnight);
  if (openToday && minute >= hours.opensMinute && minute < hours.closesMinute) {
    return OpenState.open(at(midnight, hours.closesMinute));
  }

  // Today (if it has not opened yet), then the days ahead.
  for (int k = 0; k <= kOpeningSearchDays; k++) {
    final DateTime day = midnight.add(Duration(days: k));
    if (!opensOn(day)) {
      continue;
    }
    if (k == 0 && minute >= hours.opensMinute) {
      continue;
    }
    return OpenState.closed(at(day, hours.opensMinute));
  }
  return const OpenState.closed(null);
}

/// How Nepali names the part of the day; English maps each to AM or PM.
enum ClockPeriod { earlyNight, morning, afternoon, evening, lateNight }

/// The part of the day for a minute since midnight: 00:00-03:59 early night
/// (राति, AM), 04:00-11:59 morning (बिहान), 12:00-15:59 afternoon (दिउँसो),
/// 16:00-18:59 evening (बेलुका), 19:00-23:59 late night (राति, PM).
ClockPeriod clockPeriod(int minuteOfDay) {
  final int hour = minuteOfDay ~/ 60;
  if (hour < 4) {
    return ClockPeriod.earlyNight;
  }
  if (hour < 12) {
    return ClockPeriod.morning;
  }
  if (hour < 16) {
    return ClockPeriod.afternoon;
  }
  if (hour < 19) {
    return ClockPeriod.evening;
  }
  return ClockPeriod.lateNight;
}

/// `h:mm` on a 12-hour dial (`0` -> `12:00`, `21:15` -> `9:15`), without the
/// period; the localised message adds AM/PM or बिहान/राति.
String twelveHourClock(int minuteOfDay) {
  final int hour24 = minuteOfDay ~/ 60;
  final int minute = minuteOfDay % 60;
  final int hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  return '$hour12:${minute.toString().padLeft(2, '0')}';
}

const String _devanagariDigits = '०१२३४५६७८९';

/// Nepali copy writes numbers in Devanagari digits (as the feed does); every
/// other language keeps ASCII digits.
String localDigits(String text, String languageCode) {
  if (languageCode != 'ne') {
    return text;
  }
  final StringBuffer out = StringBuffer();
  for (final int unit in text.codeUnits) {
    final int digit = unit - 0x30;
    out.write(
      digit >= 0 && digit <= 9
          ? _devanagariDigits[digit]
          : String.fromCharCode(unit),
    );
  }
  return out.toString();
}
