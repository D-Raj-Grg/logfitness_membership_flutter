import 'package:flutter_test/flutter_test.dart';
import 'package:logfitness_membership_flutter/data/visit/visit_repository.dart';
import 'package:logfitness_membership_flutter/domain/errors/app_failure.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('mapVisitResponse', () {
    test('ok carries the booked day as a plain date', () {
      final VisitRequestResult r = mapVisitResponse(200, <String, dynamic>{
        'result': 'ok',
        'visit_on': '2026-12-09',
      });
      expect(r, isA<VisitRequested>());
      expect((r as VisitRequested).visitOn, DateTime.utc(2026, 12, 9));
    });

    test('ok without a usable day is a failure, not a booking', () {
      expect(
        mapVisitResponse(200, <String, dynamic>{'result': 'ok'}),
        isA<VisitFailed>(),
      );
      expect(
        mapVisitResponse(200, <String, dynamic>{
          'result': 'ok',
          'visit_on': '2026-13-45',
        }),
        isA<VisitFailed>(),
      );
    });

    test('invalid, by 200 or 400', () {
      expect(
        mapVisitResponse(200, <String, dynamic>{'result': 'invalid'}),
        isA<VisitInvalid>(),
      );
      expect(
        mapVisitResponse(400, <String, dynamic>{'result': 'invalid'}),
        isA<VisitInvalid>(),
      );
    });

    test('rate_limited, by body or by 429', () {
      expect(
        mapVisitResponse(200, <String, dynamic>{'result': 'rate_limited'}),
        isA<VisitRateLimited>(),
      );
      expect(mapVisitResponse(429, null), isA<VisitRateLimited>());
    });

    test('a JSON-string body (some non-2xx paths) is decoded', () {
      expect(
        mapVisitResponse(429, '{"result":"rate_limited"}'),
        isA<VisitRateLimited>(),
      );
      expect(
        mapVisitResponse(200, '{"result":"ok","visit_on":"2026-12-10"}'),
        isA<VisitRequested>(),
      );
      expect(mapVisitResponse(500, 'not json'), isA<VisitFailed>());
    });

    test('anything unrecognised is a failure', () {
      expect(mapVisitResponse(500, null), isA<VisitFailed>());
      expect(
        mapVisitResponse(500, <String, dynamic>{'result': 'error'}),
        isA<VisitFailed>(),
      );
      expect(
        mapVisitResponse(200, <String, dynamic>{'result': 'banana'}),
        isA<VisitFailed>(),
      );
      expect(mapVisitResponse(200, <int>[1, 2]), isA<VisitFailed>());
    });
  });

  group('mapVisitDaysResponse', () {
    test('ok lists plain dates in order, skipping junk', () {
      final VisitDaysResult r = mapVisitDaysResponse(<String, dynamic>{
        'result': 'ok',
        'days': <Object?>['2026-12-08', 'nope', 7, '2026-12-09'],
        'branch': 'Hetauda',
      });
      expect(r, isA<VisitDaysOk>());
      expect((r as VisitDaysOk).days, <DateTime>[
        DateTime.utc(2026, 12, 8),
        DateTime.utc(2026, 12, 9),
      ]);
    });

    test('invalid or garbage is a failure', () {
      expect(
        mapVisitDaysResponse(<String, dynamic>{'result': 'invalid'}),
        isA<VisitDaysFailed>(),
      );
      expect(mapVisitDaysResponse('not json'), isA<VisitDaysFailed>());
      expect(mapVisitDaysResponse(null), isA<VisitDaysFailed>());
    });
  });

  group('isValidNepaliMobile', () {
    test('exactly ten digits starting with 9', () {
      expect(isValidNepaliMobile('9812345678'), isTrue);
      expect(isValidNepaliMobile('9701234567'), isTrue);
      for (final String bad in <String>[
        '',
        '981234567',
        '8812345678',
        '98123456789',
        '98123 5678',
        '+9779812345678',
        '981234567a',
      ]) {
        expect(isValidNepaliMobile(bad), isFalse, reason: bad);
      }
    });
  });

  group('local validation', () {
    test('a malformed booking never reaches the network', () async {
      final SupabaseVisitRepository repo = SupabaseVisitRepository(_NoClient());
      final DateTime day = DateTime.utc(2026, 12, 8);
      expect(
        await repo.requestVisit(
          fullName: '  ',
          phone: '9812345678',
          visitOn: day,
        ),
        isA<VisitInvalid>(),
      );
      expect(
        await repo.requestVisit(
          fullName: 'Ram',
          phone: '981234567',
          visitOn: day,
        ),
        isA<VisitInvalid>(),
      );
      expect(
        await repo.requestVisit(
          fullName: 'R' * (visitNameMaxLength + 1),
          phone: '9812345678',
          visitOn: day,
        ),
        isA<VisitInvalid>(),
      );
    });

    test('a long note is trimmed to the cap, not refused', () async {
      final _CapturingRepo repo = _CapturingRepo();
      // 150 Devanagari graphemes, 300 code points.
      final String note = 'कि' * 150;
      final VisitRequestResult r = await repo.requestVisit(
        fullName: 'राम थापा',
        phone: '9812345678',
        visitOn: DateTime.utc(2026, 12, 8),
        note: note,
      );
      expect(r, isA<VisitRequested>());
      final String sent = repo.body!['note']! as String;
      expect(sent.runes.length, visitNoteMaxLength);
      expect(note.startsWith(sent), isTrue);
    });

    test('a 120-code-point Devanagari name is accepted', () async {
      final _CapturingRepo repo = _CapturingRepo();
      final VisitRequestResult r = await repo.requestVisit(
        fullName: 'कि' * 60,
        phone: '9812345678',
        visitOn: DateTime.utc(2026, 12, 8),
      );
      expect(r, isA<VisitRequested>());
    });
  });

  group('capToCodePoints', () {
    test('counts code points and never splits a grapheme', () {
      expect(capToCodePoints('abc', 5), 'abc');
      expect(capToCodePoints('abcdef', 3), 'abc');
      // 'कि' is one grapheme of two code points: a cap of 3 keeps one.
      expect(capToCodePoints('किकि', 3), 'कि');
      expect(capToCodePoints('😀😀', 1), '😀');
    });
  });

  group('normaliseNepaliMobileInput', () {
    test('strips prefixes, separators and a trunk zero', () {
      expect(normaliseNepaliMobileInput('+977 9812345678'), '9812345678');
      expect(normaliseNepaliMobileInput('9779812345678'), '9812345678');
      expect(normaliseNepaliMobileInput('009779812345678'), '9812345678');
      expect(normaliseNepaliMobileInput('981-234-5678'), '9812345678');
      expect(normaliseNepaliMobileInput('981 234 5678'), '9812345678');
      expect(normaliseNepaliMobileInput('09812345678'), '9812345678');
      expect(normaliseNepaliMobileInput('+977-981-234-5678'), '9812345678');
    });

    test('leaves a plain or partly typed number alone, capped at ten', () {
      expect(normaliseNepaliMobileInput('9812345678'), '9812345678');
      expect(normaliseNepaliMobileInput('977'), '977');
      expect(normaliseNepaliMobileInput('9771234567'), '9771234567');
      expect(normaliseNepaliMobileInput('98123456789'), '9812345678');
      expect(normaliseNepaliMobileInput(''), '');
    });
  });

  group('booked-visit note', () {
    setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

    test('round-trips the day', () async {
      expect(await readBookedVisit(), isNull);
      await saveBookedVisit(DateTime.utc(2026, 12, 9));
      expect(await readBookedVisit(), DateTime.utc(2026, 12, 9));
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(kVisitBookedOnKey), '2026-12-09');
    });

    test('a garbled note reads as none', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        kVisitBookedOnKey: 'garbage',
      });
      expect(await readBookedVisit(), isNull);
    });

    test('upcoming until the day passes in Kathmandu', () {
      final DateTime day = DateTime.utc(2026, 12, 9);
      // 23:00 NPT on the 9th is 17:15 UTC: still the booked day.
      expect(
        isBookedVisitUpcoming(day, DateTime.utc(2026, 12, 9, 17, 15)),
        isTrue,
      );
      // 00:30 NPT on the 10th is 18:45 UTC on the 9th: passed.
      expect(
        isBookedVisitUpcoming(day, DateTime.utc(2026, 12, 9, 18, 45)),
        isFalse,
      );
      expect(isBookedVisitUpcoming(day, DateTime.utc(2026, 12, 1)), isTrue);
    });
  });

  test('AppFailure is what a failed result carries', () {
    final VisitRequestResult r = mapVisitResponse(500, null);
    expect((r as VisitFailed).failure, isA<AppFailure>());
  });
}

class _NoClient implements SupabaseClient {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('network must not be reached');
}

/// Answers every booking with ok, keeping the body it would have sent.
class _CapturingRepo extends SupabaseVisitRepository {
  _CapturingRepo() : super(_NoClient());

  Map<String, Object?>? body;

  @override
  Future<VisitRequestResult> send(Map<String, Object?> body) async {
    this.body = body;
    return VisitRequested(parseVisitDay(body['visit_on']! as String)!);
  }
}
