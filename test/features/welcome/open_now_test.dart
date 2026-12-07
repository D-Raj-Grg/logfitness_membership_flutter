import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/data/marketing/marketing_content.dart';
import 'package:logfitness_membership_flutter/features/welcome/open_now.dart';

/// The bundled feed's hours: Sunday to Friday, 05:00 to 21:15; Saturday closed.
const MarketingHours _hours = MarketingHours(
  days: <int>[0, 1, 2, 3, 4, 5],
  opens: '05:00',
  closes: '21:15',
  opensMinute: 5 * 60,
  closesMinute: 21 * 60 + 15,
  display: Bilingual(en: 'Sun-Fri', ne: 'आइतबार-शुक्रबार'),
  closedDisplay: Bilingual(en: 'Saturday closed', ne: 'शनिबार बन्द'),
);

/// A Kathmandu wall-clock time as the UTC instant it is (NPT = UTC+05:45).
DateTime _npt(int y, int m, int d, int h, int min) =>
    DateTime.utc(y, m, d, h, min).subtract(kathmanduOffset);

/// A Kathmandu wall-clock time as [openStateAt] reports it.
DateTime _wall(int y, int m, int d, int h, int min) =>
    DateTime.utc(y, m, d, h, min);

void main() {
  // 2026-12-06 is a Sunday; 2026-12-12 a Saturday.
  group('openStateAt', () {
    test('Sunday 04:59 is closed and opens at 05:00 the same day', () {
      final OpenState s = openStateAt(_npt(2026, 12, 6, 4, 59), _hours);
      expect(s, isA<ClosedNow>());
      expect((s as ClosedNow).opensNext, _wall(2026, 12, 6, 5, 0));
    });

    test('Sunday 05:00 is open until 21:15', () {
      final OpenState s = openStateAt(_npt(2026, 12, 6, 5, 0), _hours);
      expect(s, isA<OpenNow>());
      expect((s as OpenNow).closesAt, _wall(2026, 12, 6, 21, 15));
    });

    test('Sunday 21:14 is still open', () {
      expect(openStateAt(_npt(2026, 12, 6, 21, 14), _hours), isA<OpenNow>());
    });

    test('Sunday 21:15 is closed and opens Monday 05:00', () {
      final OpenState s = openStateAt(_npt(2026, 12, 6, 21, 15), _hours);
      expect(s, isA<ClosedNow>());
      expect((s as ClosedNow).opensNext, _wall(2026, 12, 7, 5, 0));
    });

    test('Saturday 10:00 is closed and opens Sunday 05:00', () {
      final OpenState s = openStateAt(_npt(2026, 12, 12, 10, 0), _hours);
      expect(s, isA<ClosedNow>());
      expect((s as ClosedNow).opensNext, _wall(2026, 12, 13, 5, 0));
    });

    test('Friday after closing skips Saturday to Sunday 05:00', () {
      final OpenState s = openStateAt(_npt(2026, 12, 11, 22, 0), _hours);
      expect((s as ClosedNow).opensNext, _wall(2026, 12, 13, 5, 0));
    });

    test('just after midnight Kathmandu (still the previous UTC day)', () {
      // 00:30 Monday NPT is 18:45 Sunday UTC.
      final OpenState s = openStateAt(_npt(2026, 12, 7, 0, 30), _hours);
      expect((s as ClosedNow).opensNext, _wall(2026, 12, 7, 5, 0));
    });

    test('a local (non-UTC) DateTime is read as the instant it is', () {
      final DateTime local = _npt(2026, 12, 6, 12, 0).toLocal();
      expect(openStateAt(local, _hours), isA<OpenNow>());
    });

    test('no open days: closed with no next opening', () {
      const MarketingHours none = MarketingHours(
        days: <int>[],
        opens: '05:00',
        closes: '21:15',
        opensMinute: 300,
        closesMinute: 1275,
        display: Bilingual(en: '', ne: ''),
        closedDisplay: Bilingual(en: '', ne: ''),
      );
      final OpenState s = openStateAt(_npt(2026, 12, 6, 12, 0), none);
      expect((s as ClosedNow).opensNext, isNull);
    });

    test('the factory constructors build the two states', () {
      final DateTime t = _wall(2026, 12, 6, 21, 15);
      expect(OpenState.open(t), isA<OpenNow>());
      expect(OpenState.closed(t), isA<ClosedNow>());
    });
  });

  group('clockPeriod', () {
    test('splits the day the way Nepali speaks about it', () {
      expect(clockPeriod(0), ClockPeriod.earlyNight);
      expect(clockPeriod(3 * 60 + 59), ClockPeriod.earlyNight);
      expect(clockPeriod(4 * 60), ClockPeriod.morning);
      expect(clockPeriod(5 * 60), ClockPeriod.morning);
      expect(clockPeriod(12 * 60), ClockPeriod.afternoon);
      expect(clockPeriod(16 * 60), ClockPeriod.evening);
      expect(clockPeriod(19 * 60), ClockPeriod.lateNight);
      expect(clockPeriod(21 * 60 + 15), ClockPeriod.lateNight);
    });
  });

  group('twelveHourClock', () {
    test('formats minutes of the day on a 12-hour dial', () {
      expect(twelveHourClock(0), '12:00');
      expect(twelveHourClock(5 * 60), '5:00');
      expect(twelveHourClock(12 * 60 + 5), '12:05');
      expect(twelveHourClock(21 * 60 + 15), '9:15');
    });
  });

  group('localDigits', () {
    test('Nepali gets Devanagari digits, everything else is untouched', () {
      expect(localDigits('Rs 7,920', 'ne'), 'Rs ७,९२०');
      expect(localDigits('9:15', 'ne'), '९:१५');
      expect(localDigits('Rs 7,920', 'en'), 'Rs 7,920');
    });
  });
}
